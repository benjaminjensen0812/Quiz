import './styles.css';
import './visuals/home.css';
import { categories } from './categories.js';

document.querySelector('#category-grid').innerHTML = categories.map((category) => {
  const titleId = `title-${category.id}`;
  const content = `
    <div class="card-top">
      <svg class="category-mark" aria-hidden="true"><use href="/quiz-symbols.svg#${category.id}"/></svg>
      ${category.path ? '' : '<span class="badge">Kommer snart</span>'}
    </div>
    <strong class="category-name" id="${titleId}">${category.title}</strong>
    <p>${category.description}</p>
  `;

  return category.path
    ? `<a class="card card-active" href="${category.path}" aria-labelledby="${titleId}">${content}<span class="card-action" aria-hidden="true">→</span></a>`
    : `<article class="card" aria-labelledby="${titleId}">${content}</article>`;
}).join('');
