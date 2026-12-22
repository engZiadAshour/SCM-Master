const { WebSocket, WebSocketServer } = require('ws');
const tokens = require('./authTokenService');

let webSocketServer;
let httpServer;
let upgradeHandler;

function attach(server) {
  if (webSocketServer) throw new Error('Live WebSocket feed is already attached');
  const feedPath = process.env.WS_PATH || '/live/inspections';
  webSocketServer = new WebSocketServer({ noServer: true, maxPayload: 64 * 1024 });
  httpServer = server;
  upgradeHandler = (request, socket, head) => {
    const url = new URL(request.url, 'http://localhost');
    if (url.pathname !== feedPath) {
      socket.write('HTTP/1.1 404 Not Found\r\nConnection: close\r\n\r\n');
      socket.destroy();
      return;
    }
    const protocols = String(request.headers['sec-websocket-protocol'] || '')
      .split(',').map((value) => value.trim());
    const authProtocol = protocols.find((value) => value.startsWith('fg.auth.'));
    const claims = authProtocol
      ? tokens.verify(authProtocol.slice('fg.auth.'.length))
      : null;
    if (!claims) {
      socket.write('HTTP/1.1 401 Unauthorized\r\nConnection: close\r\n\r\n');
      socket.destroy();
      return;
    }
    webSocketServer.handleUpgrade(request, socket, head, (client) => {
      webSocketServer.emit('connection', client, request, claims);
    });
  };
  server.on('upgrade', upgradeHandler);
  webSocketServer.on('connection', (socket, _request, claims) => {
    const expiresIn = Math.max(0, claims.exp * 1000 - Date.now());
    const expiryTimer = setTimeout(() => socket.close(4001, 'Authentication token expired'), expiresIn);
    expiryTimer.unref?.();
    socket.once('close', () => clearTimeout(expiryTimer));
    socket.send(JSON.stringify({
      event: 'connected',
      timestamp: new Date().toISOString(),
      data: { service: 'FreshGuard live inspection feed' }
    }));
  });
  return webSocketServer;
}

function publish(event, inspection) {
  if (!webSocketServer || webSocketServer.clients.size === 0) return;
  const message = JSON.stringify({
    event,
    timestamp: new Date().toISOString(),
    data: {
      id: inspection.id,
      inspection_id: inspection.inspection_id,
      product_type: inspection.product_type,
      status: inspection.status,
      confidence: inspection.confidence,
      defect_type: inspection.defect_type,
      needs_review: Boolean(inspection.needs_review),
      review_status: inspection.review_status,
      model_version: inspection.model_version,
      captured_at: inspection.captured_at
    }
  });
  for (const client of webSocketServer.clients) {
    if (client.readyState === WebSocket.OPEN) client.send(message);
  }
}

function close() {
  if (!webSocketServer) return;
  if (httpServer && upgradeHandler) httpServer.off('upgrade', upgradeHandler);
  for (const client of webSocketServer.clients) client.close(1001, 'Server shutting down');
  webSocketServer.close();
  webSocketServer = undefined;
  httpServer = undefined;
  upgradeHandler = undefined;
}

module.exports = { attach, publish, close };
