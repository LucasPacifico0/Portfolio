/* Páginas de apresentação: ampliar foto e mostrar o link do GitHub quando ele existir */
(() => {
  "use strict";
  const caixa = document.querySelector(".ampliar");
  const img = caixa.querySelector("img");
  document.addEventListener("click", (ev) => {
    const b = ev.target.closest(".tela__abrir");
    if (!b) return;
    const f = b.querySelector("img");
    img.src = f.currentSrc || f.src; img.alt = f.alt;
    caixa.showModal();
  });
  caixa.addEventListener("click", () => caixa.close());

  const link = document.querySelector("[data-repo]");
  if (link) fetch("https://api.github.com/users/LucasPacifico0/repos?per_page=100")
    .then((r) => (r.ok ? r.json() : []))
    .then((repos) => {
      const r = repos.find((x) => x.name.toLowerCase() === link.dataset.repo.toLowerCase());
      if (r) { link.href = r.html_url; link.hidden = false; }
    }).catch(() => {});
})();
