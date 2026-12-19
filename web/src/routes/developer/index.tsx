import { component$ } from '@builder.io/qwik';
import type { DocumentHead } from '@builder.io/qwik-city';
import Glyph from '~/components/core/glyph';
import Portrait from '~/media/omair-alattab.png?jsx';
import frame from '~/media/omair.svg?url';
import { useArabic } from '~/store/language';
import styles from './developer.module.css';

const fields = [
  {
    icon: 'binary',
    ar: ['تحليل البرمجيات', 'الهندسة العكسية وتحليل البرمجيات الخبيثة لفهم سلوكها.'],
    en: ['Software analysis', 'Reverse engineering and malware analysis to understand how programs behave.'],
  },
  {
    icon: 'radar',
    ar: [
      'العمليات الأمنية والاستجابة للحوادث',
      'تحليل التنبيهات في مركز العمليات الأمنية (SOC)، والاستجابة للحوادث، والتحقيق الجنائي الرقمي.',
    ],
    en: [
      'Security operations & incident response',
      'Alert triage as a SOC analyst, incident response and digital forensics.',
    ],
  },
  {
    icon: 'cloud',
    ar: [
      'السحابة والذكاء الاصطناعي والمخاطر',
      'هندسة البيئات السحابية وتأمينها، وأمن أنظمة الذكاء الاصطناعي، وإدارة المخاطر السيبرانية.',
    ],
    en: ['Cloud, AI & risk', 'Cloud engineering and security, AI security and cybersecurity risk management.'],
  },
  {
    icon: 'code-xml',
    ar: [
      'تطوير الويب وتطبيقات الهاتف',
      'أهتم بتصميم واجهات تجعل أدوات الأمان سهلة الاستخدام على شاشات الكمبيوتر والهاتف.',
    ],
    en: [
      'Web & mobile development',
      'I design interfaces that make security tools easier to use on desktop and mobile.',
    ],
  },
];

export const head: DocumentHead = {
  title: 'Omair Alattab | NEXARYX',
  frontmatter: {
    titleAr: 'م. عمير العطاب | NEXARYX',
    descriptionAr: 'تعرّف على م. عمير العطاب، مطوّر NEXARYX ومهندس أمن سيبراني متخصص في اختبار الاختراق.',
    descriptionEn:
      'Meet Omair Alattab, the developer behind NEXARYX and a cybersecurity engineer specializing in penetration testing.',
  },
};

export default component$(() => {
  const ar = useArabic();
  return (
    <article class={['wrap', styles.profile]}>
      <header class={styles.hero}>
        <div>
          <div class="eyebrow">{ar.value ? 'عن مطوّر المنصة' : 'Meet the developer'}</div>
          <h1>{ar.value ? 'م. عمير العطاب' : 'Omair Alattab'}</h1>
          <p class={styles.role}>
            {ar.value
              ? 'مهندس أمن سيبراني متخصص في اختبار الاختراق'
              : 'Cybersecurity engineer specializing in penetration testing'}
          </p>
          <p class={styles.bio}>
            {ar.value
              ? 'متخصص في اختبار الاختراق، وأطوّر مواقع الويب وتطبيقات الهاتف. جمعتُ هذين الاهتمامين في NEXARYX لأساعدك على اختيار أول خطوة لحماية حساباتك وأجهزتك، ومتابعة تقدّمك بالعربية والإنجليزية.'
              : 'I specialize in penetration testing and build websites and mobile apps. NEXARYX brings those interests together to help you choose a first step toward protecting your accounts and devices, then track your progress in Arabic or English.'}
          </p>
          <div class="actions">
            <a class="gold-btn" href="https://github.com/omairalattab503-web">
              <span>{ar.value ? 'حسابي على GitHub' : 'My GitHub profile'}</span>
              <Glyph class="flip" icon="next" size={18} />
            </a>
            <a class="outline-btn" href="#expertise">
              <span>{ar.value ? 'مجالات عملي' : 'My expertise'}</span>
              <Glyph icon="down" size={18} />
            </a>
          </div>
        </div>
        <div class={styles.mark}>
          <img class={styles.frame} src={frame} width="460" height="400" alt="" />
          <Portrait class={styles.portrait} alt={ar.value ? 'م. عمير العطاب' : 'Omair Alattab'} loading="eager" />
        </div>
      </header>
      <section class={styles.focus} aria-labelledby="specialty">
        <div class={styles.focusHeading}>
          <Glyph icon="scan-search" size={32} />
          <div>
            <p>{ar.value ? 'تخصصي وشغفي' : 'My specialty and passion'}</p>
            <h2 id="specialty">{ar.value ? 'اختبار الاختراق' : 'Penetration testing'}</h2>
          </div>
        </div>
        <p>
          {ar.value
            ? 'أكثر ما يشدّني في اختبار الاختراق هو كيف يمكن لتفصيل صغير في تصميم تطبيق أن يؤثر في أمانه. أحبّ أن أفهم سبب المشكلة، وأشرح أثرها بلغة واضحة، ثم أتحقّق من نجاح الإصلاح.'
            : 'What fascinates me about penetration testing is how one small design decision can affect the security of an entire app. I enjoy understanding why a problem occurs, explaining its impact in plain language and checking that the fix works.'}
        </p>
      </section>
      <section id="expertise" class={styles.expertise} aria-labelledby="work">
        <h2 id="work">{ar.value ? 'مجالات عملي' : 'My expertise'}</h2>
        <div class={styles.fields}>
          {fields.map((field) => {
            const [title, text] = ar.value ? field.ar : field.en;
            return (
              <section key={field.icon} class={styles.field}>
                <span class="medallion">
                  <Glyph icon={field.icon} size={24} />
                </span>
                <div>
                  <h3>{title}</h3>
                  <p>{text}</p>
                </div>
              </section>
            );
          })}
        </div>
      </section>
    </article>
  );
});
