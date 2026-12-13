export function setupAnswerSuggestions(input, names) {
  const datalist = input.list;
  const id = datalist.id;
  const list = document.createElement('div');
  list.id = `${id}-choices`;
  list.className = 'answer-suggestions input-suggestions';
  list.setAttribute('role', 'listbox');
  list.hidden = true;
  datalist.remove();
  input.parentElement.append(list);
  input.setAttribute('role', 'combobox');
  input.setAttribute('aria-autocomplete', 'list');
  input.setAttribute('aria-controls', list.id);
  input.setAttribute('aria-expanded', 'false');
  let matches = [], selected = 0;

  function close() {
    list.hidden = true;
    input.setAttribute('aria-expanded', 'false');
    input.removeAttribute('aria-activedescendant');
  }
  function renderSelection() {
    [...list.children].forEach((item, index) => item.setAttribute('aria-selected', String(index === selected)));
    input.setAttribute('aria-activedescendant', `${list.id}-${selected}`);
    list.children[selected]?.scrollIntoView({ block: 'nearest' });
  }
  function choose(index) {
    input.value = matches[index];
    input.dispatchEvent(new Event('input', { bubbles: true }));
    close();
  }
  input.addEventListener('input', () => {
    const value = input.value.trim().toLocaleLowerCase('da');
    const enoughLetters = (value.match(/\p{L}/gu) ?? []).length >= 3;
    matches = input.hasAttribute('list') && enoughLetters ? names.filter(name => name.toLocaleLowerCase('da').includes(value)).slice(0, 8) : [];
    selected = 0;
    list.replaceChildren(...matches.map((name, index) => {
      const option = document.createElement('button');
      option.type = 'button'; option.id = `${list.id}-${index}`; option.className = 'answer-suggestion';
      option.setAttribute('role', 'option'); option.textContent = name;
      option.addEventListener('mousedown', event => event.preventDefault());
      option.addEventListener('click', () => { choose(index); input.focus(); });
      return option;
    }));
    if (!matches.length) return close();
    list.hidden = false; input.setAttribute('aria-expanded', 'true'); renderSelection();
  });
  input.addEventListener('keydown', event => {
    if (!input.hasAttribute('list') || input.readOnly || input.disabled) return close();
    if (list.hidden) return;
    if (event.key === 'ArrowDown' || event.key === 'ArrowUp') {
      event.preventDefault();
      selected = (selected + (event.key === 'ArrowDown' ? 1 : -1) + matches.length) % matches.length;
      renderSelection();
    } else if (event.key === 'Tab' && !event.shiftKey) {
      event.preventDefault(); choose(selected);
    } else if (event.key === 'Escape') close();
  });
  input.form?.addEventListener('submit', close);
  input.addEventListener('blur', () => { window.setTimeout(close, 150); });
}
