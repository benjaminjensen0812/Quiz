import './styles.css';
import { categories } from './categories.js';

document.querySelector('#category-grid').innerHTML = categories.map((category) => {
  const titleId = `title-${category.id}`;
  const content = `
    <div class="card-top">
      <span class="category-mark ${category.id}" aria-hidden="true"></span>
      ${category.path ? '' : '<span class="badge">Kommer snart</span>'}
    </div>
    <h3 id="${titleId}">${category.title}</h3>
    <p>${category.description}</p>
  `;

  return category.path
    ? `<a class="card card-active" href="${category.path}" aria-labelledby="${titleId}">${content}<span class="card-action">Åbn kategori <span aria-hidden="true">→</span></span></a>`
    : `<article class="card" aria-labelledby="${titleId}">${content}</article>`;
}).join('');
