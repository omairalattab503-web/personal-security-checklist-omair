import { useArabic } from '~/store/language';
// src/routes/_404.tsx
import { component$ } from '@builder.io/qwik';

export default component$(() => {
  const ar = useArabic();
  return (
    <div>
      <h1>{ar.value ? '404 الصفحة غير موجودة' : '404 Not Found'}</h1>
      <p>{ar.value ? 'الصفحة التي تبحث عنها غير موجودة.' : "The page you're looking for doesn't exist."}</p>
      <a href="/">{ar.value ? 'العودة إلى الصفحة الرئيسية' : 'Go back to the homepage'}</a>
    </div>
  );
});
