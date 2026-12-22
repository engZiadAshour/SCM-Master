const { spawn } = require('child_process');
const crypto = require('crypto');
const fs = require('fs');
const http = require('http');
const net = require('net');
const os = require('os');
const path = require('path');

const root = path.join(__dirname, '..');
const wait = (milliseconds) => new Promise((resolve) => setTimeout(resolve, milliseconds));

function runNode(script, options) {
  return new Promise((resolve, reject) => {
    const child = spawn(process.execPath, [script], { stdio: 'inherit', ...options });
    child.once('error', reject);
    child.once('close', (code, signal) => resolve({ code, signal }));
  });
}

function getAvailablePort() {
  return new Promise((resolve, reject) => {
    const listener = net.createServer();
    listener.once('error', reject);
    listener.listen(0, '127.0.0.1', () => {
      const { port } = listener.address();
      listener.close((error) => error ? reject(error) : resolve(port));
    });
  });
}

async function waitForServer(server, url) {
  const deadline = Date.now() + 15000;
  while (Date.now() < deadline) {
    if (server.exitCode !== null) {
      throw new Error(`Test server exited with code ${server.exitCode}`);
    }
    try {
      const response = await fetch(`${url}/health`, { signal: AbortSignal.timeout(1000) });
      if (response.ok) return;
    } catch {
      await wait(250);
    }
  }
  throw new Error('Timed out waiting for the test server to become healthy');
}

async function stopServer(server) {
  if (!server || server.exitCode !== null) return;
  const closed = new Promise((resolve) => server.once('close', resolve));
  server.kill();
  await Promise.race([closed, wait(5000)]);
  if (server.exitCode === null) {
    server.kill();
    await closed;
  }
}

async function main() {
  const tempDir = fs.mkdtempSync(path.join(os.tmpdir(), 'freshguard-test-'));
  const port = await getAvailablePort();
  const aiPort = await getAvailablePort();
  const baseUrl = `http://127.0.0.1:${port}`;
  const videoJobId = '123e4567-e89b-42d3-a456-426614174000';
  const videoCapturedAt = new Date().toISOString();
  const authTestPassword = 'FreshGuard-test-shared-password!';
  const authTestUsers = [
    { email: 'inspector@freshguard.local', role: 'quality_inspector' },
    { email: 'quality@freshguard.local', role: 'quality_manager' },
    { email: 'manager@freshguard.local', role: 'company_manager' }
  ].map((user, index) => {
    const salt = `freshguard-test-salt-${index}`;
    return {
      ...user,
      full_name: user.role,
      facility: 'Test FreshGuard',
      salt,
      hash: crypto.scryptSync(authTestPassword, salt, 64).toString('base64url')
    };
  });
  const aiServer = http.createServer(async (req, res) => {
    const chunks = [];
    for await (const chunk of req) chunks.push(chunk);
    if (req.method === 'POST' && req.url === '/process_video') {
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ job_id: videoJobId, status: 'queued' }));
      return;
    }
    if (req.method === 'GET' && req.url === `/status/${videoJobId}`) {
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({
        job_id: videoJobId,
        stage: 'completed',
        total_frames: 10,
        processed_frames: 10,
        progress_percentage: 100,
        stats: { good: 1, bad: 1 }
      }));
      return;
    }
    if (req.method === 'GET' && req.url === `/output/${videoJobId}/results.json`) {
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({
        summary: { total_crossed_count: 2 },
        crossed_fruits: [
          {
            fruit_id: 7,
            captured_at: videoCapturedAt,
            product_type: 'orange',
            status: 'good',
            confidence: 0.96,
            needs_review: false,
            model_version: 'video-test-v1'
          },
          {
            fruit_id: 8,
            captured_at: videoCapturedAt,
            product_type: 'orange',
            status: 'defective',
            defect_type: 'rotten',
            confidence: 0.91,
            needs_review: true,
            model_version: 'video-test-v1'
          }
        ]
      }));
      return;
    }
    const body = Buffer.concat(chunks).toString('utf8');
    const field = (name) => body.match(new RegExp(`name="${name}"\\r\\n\\r\\n([^\\r]+)`))?.[1];
    const inspectionId = field('inspection_id') || 'test-ai-inspection';
    const capturedAt = field('captured_at') || new Date().toISOString();
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({
      success: true,
      inspection_id: inspectionId,
      fruit_id: inspectionId,
      captured_at: capturedAt,
      condition: 'spoiled',
      product_type: 'orange',
      predicted_class: 'rotten',
      status: 'defective',
      defect_type: 'rotten',
      confidence: 0.91,
      needs_review: true,
      size_category: null,
      model_version: 'test-ai-v1',
      probabilities: { rotten: 0.91, fresh: 0.09 },
      device_used: 'test'
    }));
  });
  await new Promise((resolve, reject) => {
    aiServer.once('error', reject);
    aiServer.listen(aiPort, '127.0.0.1', resolve);
  });
  const env = {
    ...process.env,
    DB_PATH: './data/test.db',
    PORT: String(port),
    BASE_URL: baseUrl,
    AI_SERVICE_URL: `http://127.0.0.1:${aiPort}/predict/image`,
    AUTH_USERS_JSON: JSON.stringify(authTestUsers),
    AUTH_JWT_SECRET: 'test-only-jwt-secret-at-least-thirty-two-characters',
    AUTH_TEST_PASSWORD: authTestPassword
  };
  let server;
  let exitCode = 1;

  try {
    const initialized = await runNode(path.join(__dirname, 'init-db.js'), {
      cwd: tempDir,
      env
    });
    if (initialized.code !== 0) {
      throw new Error(`Test database initialization failed (${initialized.code ?? initialized.signal})`);
    }

    server = spawn(process.execPath, [path.join(root, 'src', 'server.js')], {
      cwd: tempDir,
      env,
      stdio: 'inherit'
    });
    await waitForServer(server, baseUrl);

    const result = await runNode(path.join(__dirname, 'test-all.js'), {
      cwd: tempDir,
      env
    });
    exitCode = result.code ?? 1;
  } catch (error) {
    console.error('Full test run failed:', error.message);
  } finally {
    await stopServer(server);
    await new Promise((resolve) => aiServer.close(resolve));
    fs.rmSync(tempDir, { recursive: true, force: true });
  }

  process.exitCode = exitCode;
}

main();
