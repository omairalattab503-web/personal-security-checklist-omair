interface Article {
  ar: { title: string; description: string; body: string; warning?: string };
  title: string;
  description: string;
  slug: string;
  markdown: string;
  warningMessage?: string;
}

const articles: Article[] = [
  {
    title: 'Why security matters?',
    description: 'Why your personal digital security and privacy needs to be taken seriously.',
    ar: {
      title: 'لماذا يهمّك الأمان الرقمي؟',
      description: 'كيف تؤثر خصوصيتك وأمان حساباتك في حياتك اليومية؟',
      body: '## ما الذي تريد حمايته؟\n\nتخيّل أن تفقد الوصول إلى بريدك. قد تفقد معه وسيلة استرجاع ملفاتك وحساباتك الأخرى. ابدأ بحصر الحسابات التي تعتمد عليها، والصور والوثائق التي يصعب تعويضها، والمعلومات التي يشاركك الآخرون إياها على أساس الثقة.\n\n## من يستطيع الربط بين بياناتك؟\n\nقد تبدو صورة واحدة أو عملية بحث عابرة غير مهمة. لكن جمع الموقع وسجل التصفّح ومعلومات الحساب يربط بين أوقاتك واهتماماتك وعلاقاتك. اسأل عند تثبيت تطبيق جديد عن حاجته إلى جهات الاتصال أو الموقع، ومن يستطيع الاطلاع على هذه المعلومات.\n\n## اختر أولوياتك\n\nابدأ بما يسبب فقدانه أكبر ضرر لك. راجع [حماية البريد](/checklist/email/) ثم [تسجيل الدخول](/checklist/authentication/). انتقل إلى [أمان الأجهزة](/checklist/personal-computers/) وراجع نسخك الاحتياطية. عُد إلى القائمة عند تغيير هاتفك أو إنشاء حساب مهم.',
    },
    slug: 'importance-of-digital-security',
    markdown: '0_Why_It_Matters.md',
  },
  {
    title: 'Security List: Short Version',
    description: "Main lists too long? Here's the TL;DR",
    ar: {
      title: 'قائمة الأمان المختصرة',
      description: 'خطوات أساسية تبدأ بها قبل الانتقال إلى القوائم التفصيلية.',
      body: '## حساباتك\n\n- اختر كلمة مرور مختلفة لكل حساب واحفظها في مدير كلمات مرور.\n- فعّل المصادقة الثنائية وراجع وسيلة استرداد بريدك.\n- احتفظ برموز الاسترداد في مكان يمكنك الوصول إليه عند فقدان هاتفك.\n\n## أجهزتك واتصالاتك\n\n- راجع قفل الشاشة والتشفير والتحديثات على الهاتف والحاسوب.\n- أنشئ نسخة احتياطية واختبر استعادة ملف منها.\n- راجع إعدادات الموجّه وكلمة المرور المخصّصة لإدارته.\n- اختر تطبيق مراسلة يدعم التشفير من طرف إلى طرف.\n\n## خصوصيتك\n\nراجع جمهور منشوراتك وصلاحيات التطبيقات. عندما تتلقى طلبًا عاجلًا، تحقّق من هوية المرسل عبر قناة مستقلة. افتح [القوائم الكاملة](/checklist/) لتسجيل ما أنجزته، أو راجع [دليل البرامج](/article/privacy-software/) و[الأجهزة](/article/privacy-gadgets/).',
    },
    slug: 'short-list',
    markdown: '2_TLDR_Short_List.md',
  },
  {
    title: 'Helpful Links',
    description: 'Directory of links to additional tools, resources and information.',
    ar: {
      title: 'روابط وموارد مفيدة',
      description: 'أدلة وأدوات لمتابعة موضوعات الخصوصية والأمان.',
      body: '## اختر الموضوع أولًا\n\n- [المصادقة](/checklist/authentication/) لاختيار مدير كلمات مرور ومراجعة طرق التحقق.\n- [تصفّح الويب](/checklist/web-browsing/) لمقارنة المتصفحات ومحركات البحث والإضافات.\n- [المراسلة](/checklist/messaging/) لمراجعة تطبيقات التواصل المشفّر.\n- [الشبكات](/checklist/networks/) لمراجعة خيارات الاتصال والجدران النارية.\n\n## كيف تستخدم الدليل؟\n\nستجد أسفل كل قائمة روابط البرامج ذات الصلة حين تتوفر. افتح «النص الإنجليزي والمراجع» بجوار أي بند للاطلاع على مصادره. تحقق من تاريخ آخر تحديث ومن توافق الأداة مع جهازك قبل اختيارها.',
      warning: 'كُتب دليل الروابط الأصلي عام 2020، وقد تتغير وجهات الروابط ومحتوياتها.',
    },
    slug: 'helpful-links',
    markdown: '4_Privacy_And_Security_Links.md',
    warningMessage: 'This article was written in 2020, and needs updating.',
  },
  {
    title: 'Security Gadgets',
    description: 'Handy hardware devices that can help protect your privacy and security.',
    ar: {
      title: 'أجهزة لحماية الخصوصية',
      description: 'دليل موجز لفهم وظيفة ملحقات الأمان قبل شرائها.',
      body: '## حماية الحسابات والملفات\n\nيُستخدم مفتاح الأمان المادي عند تسجيل الدخول إلى خدمات تدعمه. قبل اختيار مفتاح تحقّق من توافقه مع منافذ أجهزتك وخطّط لاسترداد الحساب إذا فُقد. ولحفظ النسخ الاحتياطية، راجع خيارات التخزين الخارجي المشفّر.\n\n## في المكتب وأثناء السفر\n\nتحدّ مرشّحات الخصوصية من زاوية رؤية الشاشة. وتساعد أغطية الكاميرا وأقفال الحاسوب على التعامل مع مخاطر مختلفة. حدّد أولًا ما تريد حمايته، ثم راجع توافق الملحق مع جهازك.\n\n## داخل المنزل\n\nراجع [حماية الموجّه](/checklist/networks/) و[أجهزة المنزل الذكي](/checklist/smart-home/) قبل إضافة جهاز متصل جديد. قارن مدة الدعم وإمكانية التشغيل المحلي وطريقة حذف البيانات.',
      warning: 'بعض معلومات المنتجات في الدليل الأصلي قديمة. تحقّق من مواصفات المنتج قبل استخدامه.',
    },
    slug: 'privacy-gadgets',
    markdown: '6_Privacy_and-Security_Gadgets.md',
    warningMessage:
      'This article is outdated and may contain incorrect information. ' +
      'It is recommended to verify the information before using any of the products listed.',
  },
  {
    title: 'Privacy-Respecting Software',
    description: 'How to compare alternatives to the apps and services you use every day.',
    ar: {
      title: 'برامج تحترم الخصوصية',
      description: 'بدائل للتطبيقات والخدمات التي تستخدمها كل يوم.',
      body: '## كيف تقارن البدائل؟\n\nحدّد الوظائف التي تحتاج إليها، ثم قارن البيانات التي تطلبها الخدمة وخيارات تصدير ملفاتك وحذف حسابك. راجع دعم العربية وتوافق الأجهزة وإمكانية نقل بياناتك قبل الانتقال النهائي.\n\nيمكنك أيضًا تصفّح الأدوات حسب استخدامك في أقسام [البريد](/checklist/email/) و[التصفّح](/checklist/web-browsing/) و[الهواتف](/checklist/mobile-devices/).',
    },
    slug: 'privacy-software',
    markdown: '5_Privacy_Respecting_Software.md',
  },
];

export default articles;
