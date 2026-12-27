"""
gerar_vitrines.py: data/projects.json + data/vitrines.json viram:

  1. projetos/<slug>.html         página de apresentação aberta pelo "Ver projeto"
  2. <saida>/<repositorio>/       README.md + imagens/ para o repositório vitrine

Uso (na raiz do portfólio):
    pip install pillow
    python scripts/gerar_vitrines.py                  # só as páginas do site
    python scripts/gerar_vitrines.py ../vitrines      # páginas + repositórios vitrine

Para mudar um texto, edite data/vitrines.json e rode de novo.
Para trocar uma foto, substitua o arquivo em projetos/imagens/ com o mesmo nome.
"""
from __future__ import annotations

import json
import shutil
import sys
from html import escape as e
from pathlib import Path

from PIL import Image

RAIZ = Path(__file__).resolve().parent.parent
SITE = "https://lucaspacifico0.github.io/Portfolio"
STATUS = {"active": "Ativo", "in_progress": "Em andamento", "mvp": "MVP", "concluded": "Concluído"}
FONTES = "https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800&family=JetBrains+Mono:wght@400;500&display=swap"


def foto(slug: str, tela: list, classe: str = "", prioridade: bool = False) -> str:
    nome, titulo, legenda = tela
    w, h = Image.open(RAIZ / f"projetos/imagens/{slug}-{nome}.webp").size
    carga = 'fetchpriority="high"' if prioridade else 'loading="lazy"'
    return f"""<figure class="tela {classe}">
            <button type="button" class="tela__abrir" aria-label="Ampliar: {e(titulo)}"><img src="imagens/{slug}-{nome}.webp" width="{w}" height="{h}" alt="{e(titulo)}. {e(legenda)}" {carga}></button>
            <figcaption><strong>{e(titulo)}</strong> {e(legenda)}</figcaption>
          </figure>"""


def bloco(ident: str, titulo: str, corpo: str) -> str:
    return f"""
      <section class="bloco" aria-labelledby="{ident}">
        <h2 id="{ident}">{titulo}</h2>
        {corpo}
      </section>""" if corpo else ""


def pagina(p: dict, v: dict, ant: dict, prox: dict) -> str:
    slug = p["slug"]
    capa, *resto = v["telas"]
    grandes = [t for t in resto if not t[0].startswith("celular")]
    celular = [t for t in resto if t[0].startswith("celular")]
    telas = "".join(foto(slug, t) for t in grandes)
    if telas:
        telas = f'<div class="telas">{telas}</div>'
    if celular:
        telas += f'<div class="telas-celular">{"".join(foto(slug, t) for t in celular)}</div>'

    acoes = ""
    if v.get("demo"):
        acoes += f'<a class="btn btn--primary" href="{e(v["demo"][0])}">{e(v["demo"][2])}</a>'
    if p.get("github_url"):
        acoes += f'<a class="btn btn--ghost" href="{e(p["github_url"])}" target="_blank" rel="noopener">Vitrine no GitHub</a>'
    elif p.get("github_repo"):  # aparece sozinho quando o repositório existir
        acoes += f'<a class="btn btn--ghost" data-repo="{e(p["github_repo"])}" target="_blank" rel="noopener" hidden>Vitrine no GitHub</a>'

    recursos = '<ul class="recursos">' + "".join(f"<li><h3>{e(t)}</h3><p>{e(d)}</p></li>" for t, d in v["recursos"]) + "</ul>"
    passos = '<ol class="passos">' + "".join(f"<li><h3>{e(t)}</h3><p>{e(d)}</p></li>" for t, d in v["passos"]) + "</ol>" if v["passos"] else ""
    tec = '<dl class="tecnologia">' + "".join(f"<div><dt>{e(a)}</dt><dd>{e(b)}</dd></div>" for a, b in v["tecnologia"]) + "</dl>"
    equipe = '<ul class="equipe">' + "".join(
        f'<li><a href="{e(u)}" target="_blank" rel="noopener">{e(n)}</a><p>{e(d)}</p></li>' for n, u, d in v["equipe"]) + "</ul>" if v.get("equipe") else ""
    estado = f'<p>{e(v["estado"])}</p>'
    if v["proximos"]:
        estado += "<h3>Próximos passos</h3><ul class=\"proximos\">" + "".join(f"<li>{e(x)}</li>" for x in v["proximos"]) + "</ul>"
    aviso = f'<p class="aviso">{e(v["aviso"])}</p>' if v["aviso"] else ""

    return f"""<!DOCTYPE html>
<html lang="pt-BR">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>{e(p["title"])} | Lucas Pacífico</title>
  <meta name="description" content="{e(p["tagline"])}" />
  <meta name="theme-color" content="#0A0D14" />
  <link rel="icon" type="image/svg+xml" href="../assets/favicon.svg" />
  <meta property="og:title" content="{e(p["title"])} | Lucas Pacífico" />
  <meta property="og:description" content="{e(p["tagline"])}" />
  <meta property="og:type" content="article" />
  <meta property="og:url" content="{SITE}/projetos/{slug}.html" />
  <meta property="og:image" content="{SITE}/projetos/imagens/{slug}-{capa[0]}.webp" />
  <link rel="preconnect" href="https://fonts.googleapis.com" />
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
  <link href="{e(FONTES)}" rel="stylesheet" />
  <link rel="stylesheet" href="../css/style.css" />
  <link rel="stylesheet" href="../css/projeto.css" />
</head>
<body class="pg-projeto">
  <a class="skip-link" href="#main">Pular para o conteúdo</a>
  <header class="nav is-scrolled">
    <div class="container nav__inner">
      <a href="../index.html" class="nav__logo" aria-label="Início"><span class="nav__logo-mark">LP</span><span class="nav__logo-dot">.</span>dev</a>
      <a href="../index.html#projetos" class="btn btn--sm btn--ghost">Todos os projetos</a>
    </div>
  </header>

  <main id="main" class="container">
    <article>
      <header class="abertura">
        <span class="status status--{p["status"]}">{STATUS[p["status"]]}</span>
        <h1>{e(p["title"])}</h1>
        <p class="abertura__frase">{e(p["tagline"])}</p>
        <div class="abertura__acoes">{acoes}</div>
      </header>
      {foto(slug, capa, "tela--capa", True)}
      {aviso}

      <section class="sobre" aria-label="Sobre o projeto">
        <div class="sobre__texto">{"".join(f"<p>{e(x)}</p>" for x in v["intro"])}</div>
        <dl class="fatos">{"".join(f"<div><dt>{e(a)}</dt><dd>{e(b)}</dd></div>" for a, b in v["fatos"])}</dl>
      </section>
{bloco("recursos", "O que ele faz", recursos)}
{bloco("telas", "Telas", telas)}
{bloco("como", "Como funciona", passos)}
{bloco("tecnologia", "Tecnologia", tec)}
{bloco("equipe", "Equipe", equipe)}
{bloco("situacao", "Situação atual", estado)}
    </article>

    <nav class="vizinhos" aria-label="Outros projetos">
      <a href="{ant["slug"]}.html" rel="prev"><span>Anterior</span>{e(ant["title"])}</a>
      <a href="{prox["slug"]}.html" rel="next"><span>Próximo</span>{e(prox["title"])}</a>
    </nav>
  </main>

  <footer class="footer">
    <div class="container footer__inner">
      <p>© 2026 Lucas Pacífico</p>
      <a href="../index.html#contato">Entrar em contato</a>
    </div>
  </footer>

  <dialog class="ampliar" aria-label="Imagem ampliada"><button type="button" class="ampliar__fechar" aria-label="Fechar">×</button><img alt=""></dialog>
  <script src="../js/projeto.js" defer></script>
</body>
</html>
"""


def readme(p: dict, v: dict) -> str:
    """README do repositório vitrine: apresentação e fotos, sem código-fonte."""
    slug = p["slug"]
    capa, *resto = v["telas"]
    img = lambda t: f"![{t[1]}](imagens/{t[0]}.webp)"
    l = [f"# {p['title']}", "", f"**{p['tagline']}**", "", f"🔗 **[Ver a apresentação completa no portfólio]({SITE}/projetos/{slug}.html)**"]
    if v.get("demo"):
        l += ["", f"▶️ **[{v['demo'][2]}]({v['demo'][1]})**"]
    l += ["", img(capa), "", f"*{capa[1]}. {capa[2]}*"]
    l += ["", "> Este repositório é uma **vitrine**: apresenta o projeto e não contém o código-fonte." + (f"\n>\n> {v['aviso']}" if v["aviso"] else "")]
    l += ["", "## Sobre o projeto", ""] + ["\n\n".join(v["intro"])]
    l += ["", "| | |", "|---|---|"] + [f"| **{a}** | {b} |" for a, b in v["fatos"]]
    l += ["", "## O que ele faz", ""] + [f"- **{a}:** {b}" for a, b in v["recursos"]]
    if resto:
        l += ["", "## Telas"]
        for t in resto:
            if not t[0].startswith("celular"):
                l += ["", f"### {t[1]}", "", t[2], "", img(t)]
        cel = [t for t in resto if t[0].startswith("celular")]
        if cel:
            l += ["", "### No celular", "", "<p>"] + [f'  <img src="imagens/{t[0]}.webp" alt="{t[1]}" width="300">' for t in cel] + ["</p>"]
    if v["passos"]:
        l += ["", "## Como funciona", ""] + [f"{i}. **{a}:** {b}" for i, (a, b) in enumerate(v["passos"], 1)]
    l += ["", "## Tecnologia", "", "| Parte | O que usa |", "|---|---|"] + [f"| {a} | {b} |" for a, b in v["tecnologia"]]
    if v.get("equipe"):
        l += ["", "## Equipe", ""] + [f"- **[{n}]({u})**: {d}" for n, u, d in v["equipe"]]
    l += ["", "## Situação atual", "", v["estado"]]
    if v["proximos"]:
        l += ["", "Próximos passos:", ""] + [f"- {x}" for x in v["proximos"]]
    l += ["", "---", "", f"Feito por **Lucas Pacífico** · [Portfólio]({SITE}) · [LinkedIn](https://www.linkedin.com/in/lucas-pacifico/) · [GitHub](https://github.com/LucasPacifico0)", "",
          "© 2026. As imagens deste repositório não podem ser reutilizadas sem autorização.", ""]
    return "\n".join(l)


def main() -> None:
    projetos = json.loads((RAIZ / "data/projects.json").read_text("utf-8"))["projects"]
    vitrines = json.loads((RAIZ / "data/vitrines.json").read_text("utf-8"))
    projetos = sorted((p for p in projetos if p["slug"] in vitrines), key=lambda p: p["featured_order"])
    saida = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else None
    for i, p in enumerate(projetos):
        v, slug = vitrines[p["slug"]], p["slug"]
        destino = RAIZ / "projetos" / f"{slug}.html"
        destino.write_text(pagina(p, v, projetos[i - 1], projetos[(i + 1) % len(projetos)]), "utf-8")
        if saida and p.get("github_repo"):  # quem já tem github_url já tem vitrine própria
            repo = saida / p["github_repo"]
            (repo / "imagens").mkdir(parents=True, exist_ok=True)
            (repo / "README.md").write_text(readme(p, v), "utf-8")
            for t in v["telas"]:
                shutil.copy(RAIZ / f"projetos/imagens/{slug}-{t[0]}.webp", repo / "imagens" / f"{t[0]}.webp")
        print("ok", slug)


if __name__ == "__main__":
    main()
