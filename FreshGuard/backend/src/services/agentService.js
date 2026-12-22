const queries = require('../db/queries');

function isArabic(text) {
  return /[\u0600-\u06FF]/.test(text);
}

function formatNumber(value, digits = 0) {
  return Number(value || 0).toLocaleString('en-US', {
    minimumFractionDigits: digits,
    maximumFractionDigits: digits
  });
}

function answerQuestion(question, filters) {
  const text = question.toLowerCase();
  const arabic = isArabic(question);
  const stats = queries.queryStats(filters);
  const total = Number(stats.total || 0);
  const defective = Number(stats.defective || 0);
  const good = Number(stats.good || 0);
  const defectRate = total ? defective / total * 100 : 0;
  const period = filters.period_label || (filters.from || filters.to
    ? `${filters.from ? new Date(filters.from).toISOString().slice(0, 10) : 'beginning'} to ${filters.to ? new Date(filters.to).toISOString().slice(0, 10) : 'now'}`
    : 'all recorded data');

  if (/alert|notification|تنبيه|انذار|إشعار/.test(text)) {
    if (filters.from || filters.to) {
      return {
        answer: arabic
          ? 'لا تتوفر حاليًا استعلامات تنبيه مفلترة بالتاريخ.'
          : 'Date-filtered alert queries are not available yet.',
        sources: [], evidence: { available_query: 'latest alerts only' }
      };
    }
    const alerts = queries.getOverview().latest_alerts || [];
    if (!alerts.length) {
      return {
        answer: arabic ? 'لا توجد تنبيهات مسجلة في البيانات المتاحة.' : 'There are no alerts in the available data.',
        sources: ['alerts'], evidence: { count: 0 }
      };
    }
    const summary = alerts.map((alert) => `${alert.type}: ${alert.message}`).join('; ');
    return {
      answer: arabic ? `أحدث التنبيهات المسجلة: ${summary}` : `Latest recorded alerts: ${summary}`,
      sources: ['alerts'], evidence: { alerts }
    };
  }

  if (/production|produced|production amount|إنتاج|انتاج|الإنتاج|الانتاج/.test(text)) {
    const business = queries.getSummary(filters);
    return {
      answer: arabic
        ? `الإنتاج المسجل للفترة (${period}) هو ${formatNumber(business.production)}، والهالك المسجل ${formatNumber(business.waste)}.`
        : `Recorded production for ${period} is ${formatNumber(business.production)} and recorded waste is ${formatNumber(business.waste)}.`,
      sources: ['production_records', 'waste_records'],
      evidence: { production: business.production, waste: business.waste, period }
    };
  }

  if (/waste|scrap|هالك|الهالك|فاقد/.test(text)) {
    const business = queries.getSummary(filters);
    const wasteRate = Number(business.production) > 0
      ? Number(business.waste) / Number(business.production) * 100
      : null;
    const rateText = wasteRate === null
      ? (arabic ? 'ولا تتوفر كمية إنتاج لحساب نسبته' : 'and no production quantity is available to calculate a rate')
      : (arabic ? `ونسبته ${formatNumber(wasteRate, 2)}% من الإنتاج المسجل` : `${formatNumber(wasteRate, 2)}% of recorded production`);
    return {
      answer: arabic
        ? `الهالك المسجل هو ${formatNumber(business.waste)} ${rateText}.`
        : `Recorded waste is ${formatNumber(business.waste)} ${rateText}.`,
      sources: ['waste_records', 'production_records'],
      evidence: { waste: business.waste, production: business.production, waste_rate_percent: wasteRate, period }
    };
  }

  if (/profit|revenue|cost|ربح|الإيراد|الايراد|إيراد|تكلفة|التكلفة|مصروف/.test(text)) {
    const business = queries.getSummary(filters);
    const profit = Number(business.revenue) - Number(business.costs);
    return {
      answer: arabic
        ? `للفترة (${period})، الإيرادات المسجلة ${formatNumber(business.revenue, 2)}، والتكاليف ${formatNumber(business.costs, 2)}، والفرق بينهما ${formatNumber(profit, 2)}. هذه سجلات مالية وليست تقديرًا للتكلفة غير المسجلة.`
        : `For ${period}, recorded revenue is ${formatNumber(business.revenue, 2)}, recorded costs are ${formatNumber(business.costs, 2)}, and the difference is ${formatNumber(profit, 2)}. This uses recorded entries only.`,
      sources: ['revenue', 'costs'],
      evidence: { revenue: business.revenue, costs: business.costs, net_difference: profit, period }
    };
  }

  if (/confidence|ثقة|دقة النموذج/.test(text)) {
    const average = stats.average_confidence === null ? null : Number(stats.average_confidence);
    return {
      answer: average === null
        ? (arabic ? 'لا توجد نتائج فحص لحساب متوسط الثقة.' : 'There are no inspections to calculate average model confidence.')
        : (arabic ? `متوسط ثقة النموذج المسجل هو ${formatNumber(average * 100, 2)}%.` : `Recorded average model confidence is ${formatNumber(average * 100, 2)}%.`),
      sources: ['inspections'], evidence: { average_confidence: average, total, period }
    };
  }

  if (/inspection|inspections|quality|defect|defective|spoiled|فحص|فحوص|جودة|تالف|تلف|عيب|العيوب/.test(text)) {
    return {
      answer: arabic
        ? `للفترة (${period}) سُجل ${formatNumber(total)} فحصًا: ${formatNumber(good)} سليمًا و${formatNumber(defective)} تالفًا. نسبة التلف ${formatNumber(defectRate, 2)}%.`
        : `For ${period}, ${formatNumber(total)} inspections were recorded: ${formatNumber(good)} good and ${formatNumber(defective)} defective. The recorded defect rate is ${formatNumber(defectRate, 2)}%.`,
      sources: ['inspections'],
      evidence: { total, good, defective, defect_rate_percent: defectRate, period }
    };
  }

  return {
    answer: arabic
      ? 'أقدر أجيب عن الفحوصات ونسبة التلف وثقة النموذج والإنتاج والهالك والإيرادات والتكاليف والتنبيهات المسجلة. لا توجد إجابة موثقة لهذا السؤال ضمن البيانات الحالية.'
      : 'I can answer about recorded inspections, defect rate, model confidence, production, waste, revenue, costs, and alerts. I cannot support an answer to this question from the available data.',
    sources: [], evidence: { available_topics: ['inspections', 'confidence', 'production', 'waste', 'revenue', 'costs', 'alerts'] }
  };
}

function ask({ question, filters }) {
  const result = answerQuestion(question, filters);
  const generatedAt = new Date().toISOString();
  const id = queries.insertAgentLog({
    question,
    answer: result.answer,
    createdAt: generatedAt
  });
  return { id, question, ...result, generated_at: generatedAt };
}

module.exports = { answerQuestion, ask };
