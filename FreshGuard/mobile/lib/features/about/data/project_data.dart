import 'package:flutter/material.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  Domain models
// ─────────────────────────────────────────────────────────────────────────────

class ProjectSupervisor {
  const ProjectSupervisor({
    required this.nameAr,
    required this.nameEn,
    required this.titleAr,
    required this.titleEn,
    required this.icon,
    required this.accentColor,
  });

  final String nameAr;
  final String nameEn;
  final String titleAr;
  final String titleEn;
  final IconData icon;
  final Color accentColor;
}

class TeamMember {
  const TeamMember({
    required this.id,
    required this.fullName,
    required this.role,
    required this.roleEn,
    required this.teamId,
    this.isLead = false,
  });

  final String id;
  final String fullName;
  final String role;
  final String roleEn;
  final String teamId;
  final bool isLead;
}

class ProjectTeam {
  const ProjectTeam({
    required this.id,
    required this.name,
    required this.nameAr,
    required this.shortDescription,
    required this.shortDescriptionAr,
    required this.responsibilities,
    required this.responsibilitiesAr,
    required this.icon,
    required this.accentColor,
    this.members = const [],
  });

  final String id;
  final String name;
  final String nameAr;
  final String shortDescription;
  final String shortDescriptionAr;
  final List<String> responsibilities;
  final List<String> responsibilitiesAr;
  final IconData icon;
  final Color accentColor;
  final List<TeamMember> members;
}

// ─────────────────────────────────────────────────────────────────────────────
//  Mobile App Development — 9 members (official roster, approved by the lead)
// ─────────────────────────────────────────────────────────────────────────────

const _mobileMembers = <TeamMember>[
  TeamMember(
    id: 'mob-01',
    fullName: 'مؤمن أحمد عبدالحميد إبراهيم',
    role: 'قائد الفريق وتكامل النظام',
    roleEn: 'Team Leader & System Integration',
    teamId: 'mobile',
    isLead: true,
  ),
  TeamMember(
    id: 'mob-02',
    fullName: 'هناء طارق',
    role: 'تحليل النظام والتوثيق',
    roleEn: 'System Analysis & Documentation',
    teamId: 'mobile',
  ),
  TeamMember(
    id: 'mob-03',
    fullName: 'منة الله شادي',
    role: 'تنسيق UI/UX',
    roleEn: 'UI/UX Coordination',
    teamId: 'mobile',
  ),
  TeamMember(
    id: 'mob-04',
    fullName: 'إبراهيم ادهم',
    role: 'معمارية Flutter والنواة',
    roleEn: 'Flutter Architecture & Core',
    teamId: 'mobile',
  ),
  TeamMember(
    id: 'mob-05',
    fullName: 'يمنى أيمن',
    role: 'المصادقة وإدارة المستخدمين',
    roleEn: 'Authentication & User Management',
    teamId: 'mobile',
  ),
  TeamMember(
    id: 'mob-06',
    fullName: 'أحمد عادل',
    role: 'وحدة الفحص والكاميرا',
    roleEn: 'Inspection & Camera Module',
    teamId: 'mobile',
  ),
  TeamMember(
    id: 'mob-07',
    fullName: 'أحمد محمد حسان',
    role: 'مراقبة الجودة والسجل',
    roleEn: 'Quality Control & History',
    teamId: 'mobile',
  ),
  TeamMember(
    id: 'mob-08',
    fullName: 'رؤى عبدالوهاب',
    role: 'لوحة المعلومات والتقارير',
    roleEn: 'Dashboard & Reports',
    teamId: 'mobile',
  ),
  TeamMember(
    id: 'mob-09',
    fullName: 'روضة حسام',
    role: 'المساعد الذكي والتنبيهات',
    roleEn: 'AI Assistant & Notifications',
    teamId: 'mobile',
  ),
];

// ─────────────────────────────────────────────────────────────────────────────
//  Backend & Database — 5 members
// ─────────────────────────────────────────────────────────────────────────────

const _backendMembers = <TeamMember>[
  TeamMember(
    id: 'be-01',
    fullName: 'Abdelrhman Sabry',
    role: 'قائد الفريق',
    roleEn: 'Team Leader',
    teamId: 'backend',
    isLead: true,
  ),
  TeamMember(
    id: 'be-02',
    fullName: 'Esraa Eid',
    role: 'مطورة Backend',
    roleEn: 'Backend Developer',
    teamId: 'backend',
  ),
  TeamMember(
    id: 'be-03',
    fullName: 'Nour Eslam',
    role: 'مطورة قواعد بيانات',
    roleEn: 'Database Developer',
    teamId: 'backend',
  ),
  TeamMember(
    id: 'be-04',
    fullName: 'Esraa Elsayed',
    role: 'مطورة Backend',
    roleEn: 'Backend Developer',
    teamId: 'backend',
  ),
  TeamMember(
    id: 'be-05',
    fullName: 'Donia Samy',
    role: 'مطورة Backend',
    roleEn: 'Backend Developer',
    teamId: 'backend',
  ),
];

// ─────────────────────────────────────────────────────────────────────────────
//  AI & Computer Vision — 6 members
// ─────────────────────────────────────────────────────────────────────────────

const _aiCvMembers = <TeamMember>[
  TeamMember(
    id: 'cv-01',
    fullName: 'Khaled Mohamed',
    role: 'قائد الفريق',
    roleEn: 'Team Leader',
    teamId: 'ai_cv',
    isLead: true,
  ),
  TeamMember(
    id: 'cv-02',
    fullName: 'Momen Gouda',
    role: 'مهندس رؤية حاسوبية',
    roleEn: 'Computer Vision Engineer',
    teamId: 'ai_cv',
  ),
  TeamMember(
    id: 'cv-03',
    fullName: 'Mohamed Ashraf',
    role: 'مهندس تعلم آلي',
    roleEn: 'ML Engineer',
    teamId: 'ai_cv',
  ),
  TeamMember(
    id: 'cv-04',
    fullName: 'Sara Mohamed',
    role: 'مهندسة بيانات',
    roleEn: 'Data Engineer',
    teamId: 'ai_cv',
  ),
  TeamMember(
    id: 'cv-05',
    fullName: "A'laa",
    role: 'مهندسة رؤية حاسوبية',
    roleEn: 'Computer Vision Engineer',
    teamId: 'ai_cv',
  ),
  TeamMember(
    id: 'cv-06',
    fullName: 'Arwa Ashraf',
    role: 'مهندسة تعلم آلي',
    roleEn: 'ML Engineer',
    teamId: 'ai_cv',
  ),
];

// ─────────────────────────────────────────────────────────────────────────────
//  AI Agents & LLM Integration — 4 members
// ─────────────────────────────────────────────────────────────────────────────

const _agentsMembers = <TeamMember>[
  TeamMember(
    id: 'ag-01',
    fullName: 'Ziad Ashour',
    role: 'قائد الفريق',
    roleEn: 'Team Leader',
    teamId: 'ai_agents',
    isLead: true,
  ),
  TeamMember(
    id: 'ag-02',
    fullName: 'Hanin Khalid',
    role: 'مهندسة LLM',
    roleEn: 'LLM Engineer',
    teamId: 'ai_agents',
  ),
  TeamMember(
    id: 'ag-03',
    fullName: 'Mahmoud Sobhy',
    role: 'مهندس وكلاء ذكاء اصطناعي',
    roleEn: 'AI Agent Engineer',
    teamId: 'ai_agents',
  ),
  TeamMember(
    id: 'ag-04',
    fullName: 'Sabry Mohamed',
    role: 'مهندس تكامل LLM',
    roleEn: 'LLM Integration Engineer',
    teamId: 'ai_agents',
  ),
];

// ─────────────────────────────────────────────────────────────────────────────
//  Distributed Systems — 4 members
// ─────────────────────────────────────────────────────────────────────────────

const _distributedMembers = <TeamMember>[
  TeamMember(
    id: 'ds-01',
    fullName: 'Mohamed Medhat',
    role: 'قائد الفريق',
    roleEn: 'Team Leader',
    teamId: 'distributed',
    isLead: true,
  ),
  TeamMember(
    id: 'ds-02',
    fullName: 'Abdelrhman Ahmed',
    role: 'مهندس أنظمة موزعة',
    roleEn: 'Distributed Systems Engineer',
    teamId: 'distributed',
  ),
  TeamMember(
    id: 'ds-03',
    fullName: 'Ahmed Hemdan',
    role: 'مهندس أنظمة موزعة',
    roleEn: 'Distributed Systems Engineer',
    teamId: 'distributed',
  ),
  TeamMember(
    id: 'ds-04',
    fullName: 'Ammar Yasser',
    role: 'مهندس بنية خدمات',
    roleEn: 'Service Architecture Engineer',
    teamId: 'distributed',
  ),
];

// ─────────────────────────────────────────────────────────────────────────────
//  Data Analytics & Business Intelligence — 7 members
// ─────────────────────────────────────────────────────────────────────────────

const _biMembers = <TeamMember>[
  TeamMember(
    id: 'bi-01',
    fullName: 'Mohamed Adly',
    role: 'قائد الفريق',
    roleEn: 'Team Leader',
    teamId: 'bi',
    isLead: true,
  ),
  TeamMember(
    id: 'bi-02',
    fullName: 'Ahmed Monier',
    role: 'مهندس بيانات',
    roleEn: 'Data Engineer',
    teamId: 'bi',
  ),
  TeamMember(
    id: 'bi-03',
    fullName: 'Kaream Waleed',
    role: 'مطور لوحات معلومات',
    roleEn: 'Dashboard Developer',
    teamId: 'bi',
  ),
  TeamMember(
    id: 'bi-04',
    fullName: 'Momen Gouda',
    role: 'محلل بيانات',
    roleEn: 'Data Analyst',
    teamId: 'bi',
  ),
  TeamMember(
    id: 'bi-05',
    fullName: 'Sammy Mohamed',
    role: 'مهندس بيانات',
    roleEn: 'Data Engineer',
    teamId: 'bi',
  ),
  TeamMember(
    id: 'bi-06',
    fullName: 'Nourhan Hesham',
    role: 'محللة بيانات',
    roleEn: 'Data Analyst',
    teamId: 'bi',
  ),
  TeamMember(
    id: 'bi-07',
    fullName: 'Salma',
    role: 'محللة بيانات',
    roleEn: 'Data Analyst',
    teamId: 'bi',
  ),
];

// ─────────────────────────────────────────────────────────────────────────────
//  All project teams (ordered: Mobile first as host team)
// ─────────────────────────────────────────────────────────────────────────────

const List<ProjectTeam> kProjectTeams = [
  ProjectTeam(
    id: 'mobile',
    name: 'Mobile App Development',
    nameAr: 'تطوير تطبيق الموبايل',
    shortDescription:
        'User-facing Flutter app — inspection flow, results, reviews, '
        'alerts, dashboards, and AI assistant interface.',
    shortDescriptionAr:
        'تطبيق Flutter للمستخدم — مسار الفحص والنتائج والمراجعات '
        'والتنبيهات ولوحات المعلومات وواجهة المساعد الذكي.',
    responsibilities: [
      'System analysis, UX design, and user flows',
      'Authentication, session management, and role-based navigation',
      'Product & batch selection and image capture / upload',
      'AI result display and human review workflow',
      'Inspection history, alerts, and notification handling',
      'Executive dashboards and report screens',
      'AI assistant chat interface',
      'Offline queue with sync-on-reconnect',
    ],
    responsibilitiesAr: [
      'تحليل المتطلبات وتصميم تجربة الاستخدام ومسارات العمل',
      'تسجيل الدخول وإدارة الجلسة والتنقل وفق الأدوار',
      'اختيار المنتج والدفعة والتقاط الصور أو رفعها',
      'عرض نتائج AI ومسار المراجعة البشرية',
      'سجل الفحوصات والتنبيهات ومعالجة الإشعارات',
      'لوحات المعلومات التنفيذية وشاشات التقارير',
      'واجهة المحادثة مع المساعد الذكي',
      'قائمة الانتظار دون اتصال مع مزامنة عند العودة',
    ],
    icon: Icons.phone_iphone_rounded,
    accentColor: Color(0xFF145C43),
    members: _mobileMembers,
  ),
  ProjectTeam(
    id: 'backend',
    name: 'Backend & Database',
    nameAr: 'الخادم وقاعدة البيانات',
    shortDescription:
        'REST APIs, authentication, database, roles & permissions, '
        'inspection orchestration, and data services.',
    shortDescriptionAr: 'واجهات REST API والمصادقة وقاعدة البيانات والصلاحيات '
        'وتنسيق عمليات الفحص وخدمات البيانات.',
    responsibilities: [
      'Database schema design — products, batches, inspections, decisions',
      'Authentication (JWT) and role-based access control',
      'Inspection creation, status management, and AI orchestration',
      'Human review submission and decision recording',
      'Alerts, events, and notification dispatch',
      'Analytics and BI data endpoints',
      'Image storage and URL management',
      'API documentation (Swagger / OpenAPI)',
    ],
    responsibilitiesAr: [
      'تصميم قاعدة البيانات — المنتجات والدفعات والفحوصات والقرارات',
      'المصادقة بـ JWT والتحكم في الصلاحيات حسب الأدوار',
      'إنشاء الفحوصات وإدارة الحالات والتنسيق مع AI',
      'استقبال قرارات المراجعة البشرية وتسجيلها',
      'التنبيهات والأحداث وإرسال الإشعارات',
      'نقاط نهاية بيانات التحليلات ولوحات المعلومات',
      'تخزين الصور وإدارة روابطها',
      'توثيق API بمعيار Swagger / OpenAPI',
    ],
    icon: Icons.dns_rounded,
    accentColor: Color(0xFF3366A8),
    members: _backendMembers,
  ),
  ProjectTeam(
    id: 'ai_cv',
    name: 'AI & Computer Vision',
    nameAr: 'الذكاء الاصطناعي والرؤية الحاسوبية',
    shortDescription:
        'Model training, defect detection, confidence scoring, and '
        'inspection result schema for fruits & vegetables.',
    shortDescriptionAr: 'تدريب النماذج واكتشاف العيوب وتسجيل درجة الثقة '
        'وعقد نتيجة الفحص للخضروات والفاكهة.',
    responsibilities: [
      'Dataset preparation and augmentation',
      'Model training, evaluation, and versioning',
      'Defect and spoilage classification per product category',
      'Confidence scoring and uncertainty estimation',
      'Review-needed flag logic',
      'Inference API endpoint and performance benchmarks',
      'Model card and integration documentation',
    ],
    responsibilitiesAr: [
      'تجهيز مجموعة البيانات وتوسيعها',
      'تدريب النماذج وتقييمها وإدارة الإصدارات',
      'تصنيف العيوب وعلامات التلف لكل فئة منتج',
      'احتساب درجة الثقة وتقدير حالة عدم اليقين',
      'منطق تحديد الحالات التي تحتاج مراجعة بشرية',
      'نقطة نهاية الاستدلال ومعايير الأداء',
      'توثيق النموذج وعقد التكامل',
    ],
    icon: Icons.center_focus_strong_rounded,
    accentColor: Color(0xFF6B3FA0),
    members: _aiCvMembers,
  ),
  ProjectTeam(
    id: 'ai_agents',
    name: 'AI Agents & LLM Integration',
    nameAr: 'وكلاء الذكاء الاصطناعي وتكامل LLM',
    shortDescription:
        'Conversational AI assistant for data queries, report summaries, '
        'and backend-mediated tool usage.',
    shortDescriptionAr:
        'مساعد ذكي للمحادثة والاستعلام عن البيانات وتلخيص التقارير '
        'واستدعاء الأدوات عبر Backend.',
    responsibilities: [
      'Conversational agent design and prompt engineering',
      'Quality, production, and report query handling',
      'Tool definitions and backend-mediated tool calls',
      'Role-aware response scoping',
      'Source citation and temporal context',
      'Hallucination prevention and factual grounding',
      'Agent API contract and integration guide',
    ],
    responsibilitiesAr: [
      'تصميم الوكيل المحادثاتي وهندسة الـ Prompts',
      'معالجة استعلامات الجودة والإنتاج والتقارير',
      'تعريف الأدوات واستدعاؤها عبر Backend',
      'تحديد نطاق الإجابات وفق دور المستخدم',
      'الاستشهاد بالمصادر وتحديد الفترة الزمنية',
      'منع الاختلاق وتأسيس الإجابات على بيانات حقيقية',
      'عقد API للوكيل ودليل التكامل',
    ],
    icon: Icons.smart_toy_rounded,
    accentColor: Color(0xFFB06000),
    members: _agentsMembers,
  ),
  ProjectTeam(
    id: 'distributed',
    name: 'Distributed Systems',
    nameAr: 'الأنظمة الموزعة',
    shortDescription:
        'Service communication, event streaming, reliability, retries, '
        'idempotency, and real-time update delivery.',
    shortDescriptionAr:
        'التواصل بين الخدمات وتدفق الأحداث والاعتمادية وإعادة المحاولة '
        'وIdempotency وتوصيل التحديثات الفورية.',
    responsibilities: [
      'Service boundary definition and decomposition',
      'Event / message bus design and implementation',
      'Real-time update delivery (WebSocket / push)',
      'Retry strategies and timeout handling',
      'Idempotency guarantees for critical operations',
      'Service health monitoring and failure recovery',
      'Scalability and load distribution design',
    ],
    responsibilitiesAr: [
      'تحديد حدود الخدمات وتفكيكها',
      'تصميم قناة الأحداث أو الرسائل وتنفيذها',
      'توصيل التحديثات الفورية عبر WebSocket أو Push',
      'استراتيجيات إعادة المحاولة والمهل الزمنية',
      'ضمان Idempotency للعمليات الحساسة',
      'مراقبة صحة الخدمات والتعافي من الأعطال',
      'تصميم التوسع وتوزيع الحمل',
    ],
    icon: Icons.hub_rounded,
    accentColor: Color(0xFF0A7A6A),
    members: _distributedMembers,
  ),
  ProjectTeam(
    id: 'bi',
    name: 'Data Analytics & Business Intelligence',
    nameAr: 'تحليل البيانات وذكاء الأعمال',
    shortDescription:
        'Quality indicators, production metrics, waste and financial '
        'definitions, dashboards, and management reports.',
    shortDescriptionAr: 'مؤشرات الجودة وإنتاج الكميات وتعريفات الهالك والمالية '
        'ولوحات المعلومات وتقارير الإدارة.',
    responsibilities: [
      'KPI definition in coordination with management and other teams',
      'Production volume, inspection result, and defect analysis',
      'Waste, cost, revenue, and net-profit metric definitions',
      'Dashboard and report design',
      'Metric source, formula, and time-period documentation',
      'Collaboration with Backend on data APIs for analytics',
    ],
    responsibilitiesAr: [
      'تعريف مؤشرات الأداء بالتنسيق مع الإدارة وبقية التيمات',
      'تحليل كميات الإنتاج ونتائج الفحص والعيوب',
      'تعريف مؤشرات الهالك والتكلفة والإيراد وصافي الربح',
      'تصميم لوحات المعلومات والتقارير',
      'توثيق مصدر كل مؤشر ومعادلته والفترة الزمنية',
      'التعاون مع Backend لتحديد APIs البيانات للتحليلات',
    ],
    icon: Icons.query_stats_rounded,
    accentColor: Color(0xFFB74438),
    members: _biMembers,
  ),
];

// ─────────────────────────────────────────────────────────────────────────────
//  Project Supervisors
// ─────────────────────────────────────────────────────────────────────────────

const List<ProjectSupervisor> kProjectSupervisors = [
  ProjectSupervisor(
    nameAr: 'أ.د. مصطفى جاد الحق',
    nameEn: 'Prof. Dr. Mostafa Gad El-Haq',
    titleAr: 'عميد الكلية',
    titleEn: 'Dean of the Faculty',
    icon: Icons.account_balance_rounded,
    accentColor: Color(0xFF103E30),
  ),
  ProjectSupervisor(
    nameAr: 'أ.د. رشدي فاروق',
    nameEn: 'Prof. Dr. Rushdi Farouq',
    titleAr: 'وكيل الكلية',
    titleEn: 'Vice Dean of the Faculty',
    icon: Icons.account_balance_outlined,
    accentColor: Color(0xFF145C43),
  ),
  ProjectSupervisor(
    nameAr: 'د. يوسف الفياض',
    nameEn: 'Dr. Yousef Al-Fayyad',
    titleAr: 'المشرف الأكاديمي',
    titleEn: 'Academic Supervisor',
    icon: Icons.school_rounded,
    accentColor: Color(0xFF3366A8),
  ),
  ProjectSupervisor(
    nameAr: 'م. زكريا أحمد',
    nameEn: 'Eng. Zakaria Ahmed',
    titleAr: 'المشرف التقني',
    titleEn: 'Technical Supervisor',
    icon: Icons.engineering_rounded,
    accentColor: Color(0xFF6B3FA0),
  ),
  ProjectSupervisor(
    nameAr: 'م. بسمة أمين',
    nameEn: 'Eng. Basma Amin',
    titleAr: 'المشرف التقني',
    titleEn: 'Technical Supervisor',
    icon: Icons.engineering_rounded,
    accentColor: Color(0xFF6B3FA0),
  ),
];
