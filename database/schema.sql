-- =====================================================================
--  PORTFÓLIO — Lucas Pacífico Medeiros Formiga Moreira
--  Modelagem relacional MySQL 8.0+  |  utf8mb4  |  InnoDB
--
--  Entidades:
--    projects              → projeto exibido no portfólio
--    project_categories    → categorias de filtro (N por projeto)
--    technologies          → catálogo de tecnologias (badges)
--    project_technologies  → relação N:N projeto ↔ tecnologia
--    project_metrics       → métricas de impacto (negócio / técnica)
--    project_embeddings    → (IA Ready) vetores p/ busca semântica / RAG
--    v_portfolio_projects  → VIEW que entrega tudo pronto em JSON
-- =====================================================================

CREATE DATABASE IF NOT EXISTS portfolio
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;

USE portfolio;

SET FOREIGN_KEY_CHECKS = 0;
DROP VIEW  IF EXISTS v_portfolio_projects;
DROP TABLE IF EXISTS project_embeddings;
DROP TABLE IF EXISTS project_metrics;
DROP TABLE IF EXISTS project_technologies;
DROP TABLE IF EXISTS project_categories;
DROP TABLE IF EXISTS technologies;
DROP TABLE IF EXISTS projects;
SET FOREIGN_KEY_CHECKS = 1;

-- ---------------------------------------------------------------------
-- 1. PROJECTS
-- ---------------------------------------------------------------------
CREATE TABLE projects (
  id               INT UNSIGNED     NOT NULL AUTO_INCREMENT,
  slug             VARCHAR(80)      NOT NULL,                 -- identificador de URL: "everycapital"
  title            VARCHAR(120)     NOT NULL,
  tagline          VARCHAR(160)     NOT NULL,                 -- frase curta do card
  summary          TEXT             NOT NULL,                 -- descrição técnica
  impact           VARCHAR(255)     NULL,                     -- resultado comercial em 1 linha (Growth)
  status           ENUM('active','in_progress','mvp','concluded')
                                    NOT NULL DEFAULT 'in_progress',
  category         ENUM('ai_data','database','web_dev','saas','client_work')
                                    NOT NULL,                 -- categoria PRINCIPAL
  github_url       VARCHAR(255)     NULL,
  github_repo      VARCHAR(120)     NULL,                     -- nome do repositório vitrine (o botão aparece quando ele existir)
  live_url         VARCHAR(255)     NULL,                     -- página "Ver projeto": projetos/<slug>.html
  cover_image      VARCHAR(255)     NULL,                     -- caminho relativo: assets/everycapital.webp
  is_featured      BOOLEAN          NOT NULL DEFAULT FALSE,
  featured_order   SMALLINT UNSIGNED NOT NULL DEFAULT 999,    -- menor = aparece primeiro
  is_published     BOOLEAN          NOT NULL DEFAULT TRUE,    -- rascunho = FALSE
  started_at       DATE             NULL,
  finished_at      DATE             NULL,
  created_at       TIMESTAMP        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at       TIMESTAMP        NOT NULL DEFAULT CURRENT_TIMESTAMP
                                    ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_projects_slug (slug),
  KEY ix_projects_listing (is_published, featured_order),
  KEY ix_projects_category (category),
  CONSTRAINT ck_projects_dates
    CHECK (finished_at IS NULL OR started_at IS NULL OR finished_at >= started_at)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 2. PROJECT_CATEGORIES  (um projeto pode aparecer em vários filtros)
--    Ex.: EveryCapital = SaaS + Banco de Dados + IA/Data
-- ---------------------------------------------------------------------
CREATE TABLE project_categories (
  project_id  INT UNSIGNED NOT NULL,
  category    ENUM('ai_data','database','web_dev','saas','client_work') NOT NULL,
  PRIMARY KEY (project_id, category),
  KEY ix_pc_category (category),
  CONSTRAINT fk_pc_project FOREIGN KEY (project_id)
    REFERENCES projects (id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 3. TECHNOLOGIES  (catálogo único — evita "MySQL", "mysql", "MySql")
-- ---------------------------------------------------------------------
CREATE TABLE technologies (
  id            SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name          VARCHAR(60)  NOT NULL,                        -- rótulo do badge
  slug          VARCHAR(60)  NOT NULL,
  pillar        ENUM('python','backend','database','ai_data','frontend','tools') NOT NULL,
  is_highlight  BOOLEAN      NOT NULL DEFAULT FALSE,          -- badge ciano em destaque
  PRIMARY KEY (id),
  UNIQUE KEY uq_tech_slug (slug),
  UNIQUE KEY uq_tech_name (name)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 4. PROJECT_TECHNOLOGIES  (N:N)
-- ---------------------------------------------------------------------
CREATE TABLE project_technologies (
  project_id     INT UNSIGNED      NOT NULL,
  technology_id  SMALLINT UNSIGNED NOT NULL,
  display_order  TINYINT UNSIGNED  NOT NULL DEFAULT 0,
  PRIMARY KEY (project_id, technology_id),
  KEY ix_pt_technology (technology_id),
  CONSTRAINT fk_pt_project    FOREIGN KEY (project_id)
    REFERENCES projects (id)     ON DELETE CASCADE,
  CONSTRAINT fk_pt_technology FOREIGN KEY (technology_id)
    REFERENCES technologies (id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 5. PROJECT_METRICS  (prova de resultado — estilo Growth)
-- ---------------------------------------------------------------------
CREATE TABLE project_metrics (
  id             INT UNSIGNED     NOT NULL AUTO_INCREMENT,
  project_id     INT UNSIGNED     NOT NULL,
  label          VARCHAR(80)      NOT NULL,                   -- "Perfis suportados"
  value          VARCHAR(40)      NOT NULL,                   -- "CPF + CNPJ", "95", "-40%"
  unit           VARCHAR(20)      NULL,                       -- "%", "ms", "pts"
  metric_type    ENUM('business','technical') NOT NULL DEFAULT 'technical',
  display_order  TINYINT UNSIGNED NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  KEY ix_pm_project (project_id, display_order),
  CONSTRAINT fk_pm_project FOREIGN KEY (project_id)
    REFERENCES projects (id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 6. PROJECT_EMBEDDINGS  (IA Ready — opcional)
--    Guarda o vetor gerado por um modelo de embeddings a partir de
--    title + summary + stack. Permite busca semântica ("projetos com
--    dashboards financeiros") ou um chatbot RAG no portfólio.
--    Em MySQL 9+/HeatWave você pode trocar JSON por tipo VECTOR.
-- ---------------------------------------------------------------------
CREATE TABLE project_embeddings (
  project_id   INT UNSIGNED NOT NULL,
  model        VARCHAR(80)  NOT NULL,                         -- ex.: "text-embedding-3-small"
  embedding    JSON         NOT NULL,                         -- [0.0123, -0.98, ...]
  source_hash  CHAR(64)     NOT NULL,                         -- SHA-256 do texto: regera só se mudar
  created_at   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (project_id, model),
  CONSTRAINT fk_pe_project FOREIGN KEY (project_id)
    REFERENCES projects (id) ON DELETE CASCADE
) ENGINE=InnoDB;


-- =====================================================================
--  SEED — TECNOLOGIAS
-- =====================================================================
INSERT INTO technologies (name, slug, pillar, is_highlight) VALUES
  ('Python',        'python',       'python',   TRUE),
  ('MySQL',         'mysql',        'database', TRUE),
  ('Modelagem de Dados', 'data-modeling', 'database', TRUE),
  ('Pandas',        'pandas',       'ai_data',  FALSE),
  ('IA / ML',       'ai-ml',        'ai_data',  TRUE),
  ('Data Viz',      'data-viz',     'ai_data',  FALSE),
  ('HTML5',         'html5',        'frontend', FALSE),
  ('CSS3',          'css3',         'frontend', FALSE),
  ('JavaScript',    'javascript',   'frontend', TRUE),
  ('Tailwind CSS',  'tailwind',     'frontend', FALSE),
  ('React',         'react',        'frontend', FALSE),
  ('Node.js',       'nodejs',       'backend',  TRUE),
  ('Git / GitHub',  'git',          'tools',    FALSE),
  ('SEO',           'seo',          'tools',    FALSE),
  ('FastAPI', 'fastapi', 'backend', TRUE),
  ('Machine Learning', 'machine-learning', 'ai_data', TRUE),
  ('Power BI', 'power-bi', 'ai_data', FALSE),
  ('Docker', 'docker', 'tools', FALSE),
  ('Claude', 'claude', 'ai_data', TRUE),
  ('WebGL', 'webgl', 'frontend', FALSE),
  ('macOS', 'macos', 'tools', FALSE),
  ('IA local', 'ia-local', 'ai_data', TRUE),
  ('Reconhecimento de voz', 'reconhecimento-de-voz', 'ai_data', TRUE),
  ('Whisper', 'whisper', 'ai_data', FALSE),
  ('Ollama', 'ollama', 'ai_data', FALSE),
  ('SQLite', 'sqlite', 'database', FALSE),
  ('PostgreSQL', 'postgresql', 'database', FALSE),
  ('Supabase', 'supabase', 'database', FALSE),
  ('PWA', 'pwa', 'frontend', FALSE),
  ('Web Scraping', 'web-scraping', 'python', FALSE),
  ('Vite', 'vite', 'frontend', FALSE);


-- =====================================================================
--  SEED — PROJETOS
--  ⚠ Métricas abaixo são FACTUAIS/QUALITATIVAS. Substitua por números
--    reais assim que tiver (ex.: nota Lighthouse, nº de clientes,
--    aumento de agendamentos) — número real converte mais que adjetivo.
-- =====================================================================
INSERT INTO projects
  (slug, title, tagline, summary, impact, status, category,
   github_url, github_repo, live_url, cover_image, is_featured, featured_order)
VALUES
  ('everyfounder', 'EveryFounder',
   'Sites profissionais e acessíveis para micro e pequenas empresas.',
   'Plataforma digital para desenvolvimento e entrega de websites profissionais para PMEs: processo padronizado de briefing, design, desenvolvimento e publicação, com foco em performance, SEO e conversão.',
   'Coloca negócios locais no digital com um site que gera contato, não só presença.',
   'active', 'saas',
   NULL, 'Vitrine-EveryFounder', 'projetos/everyfounder.html',
   'projetos/imagens/everyfounder-inicio.webp', TRUE, 1),

  ('everycapital', 'EveryCapital',
   'Gestão financeira pessoal e empresarial (CPF/CNPJ) orientada a dados.',
   'Plataforma web de controle financeiro: contas, receitas e despesas, compras parceladas, metas, relatórios em PDF e cotações da bolsa, do câmbio e de criptomoedas. Plano grátis e Premium, com os limites aplicados no servidor.',
   'Transforma extrato bruto em decisão: para onde o dinheiro vai e o que ajustar.',
   'in_progress', 'saas',
   'https://github.com/LucasPacifico0/Vitrine---EveryCapital', NULL, 'projetos/everycapital.html',
   'projetos/imagens/everycapital-visao-geral.webp', TRUE, 2),

  ('revizai', 'RevizAI',
   'Inteligência de estudos feita só para o ENEM.',
   'Cruza o que mais cai na prova, o que o estudante mais erra e quanta energia ele tem no dia para montar o plano de estudo. Inclui Modo Foco, mapa de calor dos assuntos e relatórios em PDF.',
   'Troca o cronograma fixo por um plano que muda com o estudante.',
   'in_progress', 'ai_data',
   NULL, 'Vitrine-RevizAI', 'projetos/revizai.html',
   'projetos/imagens/revizai-painel.webp', FALSE, 3),

  ('painel-garmin', 'Painel Garmin + Claude',
   'Meus treinos e minha recuperação na tela do Mac, atualizados sozinhos.',
   'Widget grande que mora na mesa do Mac e lê os dados do relógio Garmin: energia, sono, carga de treino, evolução e um corpo em 3D com a fadiga estimada de cada músculo. A ficha de musculação é enviada pelo Claude, em conversa.',
   'Responde em segundos se hoje é dia de treinar forte ou de descansar.',
   'active', 'ai_data',
   NULL, 'Vitrine-Painel-Garmin-Claude', 'projetos/painel-garmin.html',
   'projetos/imagens/painel-garmin-hoje.webp', FALSE, 4),

  ('jarvis', 'Jarvis',
   'Assistente de voz em português que roda no próprio computador.',
   'Abre aplicativos, projetos e sites, digita o que eu falo, clica, rola a página e cuida de tarefas e lembretes. Voz, escuta e inteligência rodam na máquina, sem mensalidade e sem enviar áudio para a internet.',
   'Menos teclado e mouse: o computador obedece por voz.',
   'active', 'ai_data',
   NULL, 'Vitrine-Jarvis', 'projetos/jarvis.html',
   'projetos/imagens/jarvis-tarde.webp', FALSE, 5),

  ('everynutri', 'EveryNutri',
   'O plano do consultório, seguido no dia a dia.',
   'Aplicação web em que o paciente registra o que comeu em medidas caseiras, vê quanto falta para as metas do plano e chega à consulta com um relatório em PDF. Usa a tabela brasileira de alimentos TACO.',
   'Reduz o atrito entre consulta e rotina: o plano sai do PDF e vira acompanhamento.',
   'mvp', 'saas',
   NULL, 'Vitrine-EveryNutri', 'projetos/everynutri.html',
   'projetos/imagens/everynutri-painel.webp', FALSE, 6),

  ('radar-estagios', 'Radar de Estágios',
   'Vagas de estágio em tecnologia reunidas em um só painel.',
   'Robôs procuram vagas de estágio em sites de emprego, removem as repetidas, classificam por área e guardam no banco. O painel mostra as novas primeiro, com uma nota de aderência ao meu perfil.',
   'Uma tela no lugar de várias buscas repetidas todo dia.',
   'mvp', 'database',
   NULL, 'Vitrine-Radar-de-Estagios', 'projetos/radar-estagios.html',
   'projetos/imagens/radar-estagios-feed.webp', FALSE, 7),

  ('clinica-dra-gabriela', 'Clínica Dra. Gabriela Medeiros',
   'Site institucional para angiologia e cirurgia vascular.',
   'Site da angiologista e cirurgiã vascular Dra. Gabriela Medeiros: apresentação, tratamentos, perguntas frequentes, carrossel de vídeos educativos e caminho direto para o agendamento pelo WhatsApp.',
   'Presença digital profissional que transmite confiança ao paciente antes da consulta.',
   'concluded', 'client_work',
   NULL, 'Vitrine-Clinica-Dra-Gabriela', 'projetos/clinica-dra-gabriela.html',
   'projetos/imagens/clinica-dra-gabriela-ilustracao.webp', FALSE, 8),

  ('tonny-cabelos', 'Tonny Cabelos',
   'Landing page comercial focada em agendamentos.',
   'Landing page para salão de beleza estruturada para conversão: proposta de valor no topo, prova social, serviços e CTA de agendamento sempre visível.',
   'Página desenhada com um único objetivo: transformar visita em horário marcado.',
   'concluded', 'client_work',
   NULL, 'Vitrine-Tonny-Cabelos', 'projetos/tonny-cabelos.html',
   'projetos/imagens/tonny-cabelos-ilustracao.webp', FALSE, 9),

  ('projeto-locadora', 'Sistema de Locadora de Veículos',
   'Sistema de locação de veículos: regras de negócio em Python e painel web interativo.',
   'Começou como sistema em linha de comando em Python (cadastro de veículos, clientes e colaboradores, controle de estoque, seguro de 25% e desconto progressivo de 5%, 10% e 20%) e ganhou um front-end web com painel, simulação de valor em tempo real, comprovante, devolução e relatório financeiro.',
   'Precificação automatizada: do pedido ao comprovante sem nenhuma conta manual.',
   'concluded', 'database',
   NULL, 'Vitrine-Locadora-de-Veiculos', 'projetos/projeto-locadora.html',
   'projetos/imagens/projeto-locadora-painel.webp', FALSE, 10);

INSERT INTO project_categories (project_id, category)
SELECT p.id, c.category FROM projects p JOIN (
  SELECT 'everyfounder' AS slug, 'saas' AS category UNION ALL
  SELECT 'everyfounder', 'web_dev' UNION ALL
  SELECT 'everycapital', 'saas' UNION ALL
  SELECT 'everycapital', 'database' UNION ALL
  SELECT 'everycapital', 'ai_data' UNION ALL
  SELECT 'revizai', 'ai_data' UNION ALL
  SELECT 'revizai', 'database' UNION ALL
  SELECT 'revizai', 'saas' UNION ALL
  SELECT 'painel-garmin', 'ai_data' UNION ALL
  SELECT 'jarvis', 'ai_data' UNION ALL
  SELECT 'everynutri', 'saas' UNION ALL
  SELECT 'everynutri', 'database' UNION ALL
  SELECT 'radar-estagios', 'database' UNION ALL
  SELECT 'radar-estagios', 'ai_data' UNION ALL
  SELECT 'radar-estagios', 'web_dev' UNION ALL
  SELECT 'clinica-dra-gabriela', 'client_work' UNION ALL
  SELECT 'clinica-dra-gabriela', 'web_dev' UNION ALL
  SELECT 'tonny-cabelos', 'client_work' UNION ALL
  SELECT 'tonny-cabelos', 'web_dev' UNION ALL
  SELECT 'projeto-locadora', 'database' UNION ALL
  SELECT 'projeto-locadora', 'web_dev'
) c ON c.slug = p.slug;

INSERT INTO project_technologies (project_id, technology_id, display_order)
SELECT p.id, t.id, s.ord FROM (
  SELECT 'everyfounder' AS p, 'HTML5' AS t, 1 AS ord UNION ALL
  SELECT 'everyfounder', 'CSS3', 2 UNION ALL
  SELECT 'everyfounder', 'JavaScript', 3 UNION ALL
  SELECT 'everyfounder', 'SEO', 4 UNION ALL
  SELECT 'everycapital', 'JavaScript', 1 UNION ALL
  SELECT 'everycapital', 'Node.js', 2 UNION ALL
  SELECT 'everycapital', 'MySQL', 3 UNION ALL
  SELECT 'everycapital', 'Modelagem de Dados', 4 UNION ALL
  SELECT 'everycapital', 'Tailwind CSS', 5 UNION ALL
  SELECT 'everycapital', 'Data Viz', 6 UNION ALL
  SELECT 'revizai', 'Python', 1 UNION ALL
  SELECT 'revizai', 'FastAPI', 2 UNION ALL
  SELECT 'revizai', 'Machine Learning', 3 UNION ALL
  SELECT 'revizai', 'MySQL', 4 UNION ALL
  SELECT 'revizai', 'Tailwind CSS', 5 UNION ALL
  SELECT 'revizai', 'JavaScript', 6 UNION ALL
  SELECT 'revizai', 'Power BI', 7 UNION ALL
  SELECT 'revizai', 'Docker', 8 UNION ALL
  SELECT 'painel-garmin', 'Python', 1 UNION ALL
  SELECT 'painel-garmin', 'Claude', 2 UNION ALL
  SELECT 'painel-garmin', 'Data Viz', 3 UNION ALL
  SELECT 'painel-garmin', 'JavaScript', 4 UNION ALL
  SELECT 'painel-garmin', 'WebGL', 5 UNION ALL
  SELECT 'painel-garmin', 'macOS', 6 UNION ALL
  SELECT 'jarvis', 'Python', 1 UNION ALL
  SELECT 'jarvis', 'IA local', 2 UNION ALL
  SELECT 'jarvis', 'Reconhecimento de voz', 3 UNION ALL
  SELECT 'jarvis', 'Whisper', 4 UNION ALL
  SELECT 'jarvis', 'Ollama', 5 UNION ALL
  SELECT 'jarvis', 'SQLite', 6 UNION ALL
  SELECT 'jarvis', 'JavaScript', 7 UNION ALL
  SELECT 'everynutri', 'JavaScript', 1 UNION ALL
  SELECT 'everynutri', 'HTML5', 2 UNION ALL
  SELECT 'everynutri', 'CSS3', 3 UNION ALL
  SELECT 'everynutri', 'PostgreSQL', 4 UNION ALL
  SELECT 'everynutri', 'Supabase', 5 UNION ALL
  SELECT 'everynutri', 'PWA', 6 UNION ALL
  SELECT 'radar-estagios', 'Python', 1 UNION ALL
  SELECT 'radar-estagios', 'FastAPI', 2 UNION ALL
  SELECT 'radar-estagios', 'MySQL', 3 UNION ALL
  SELECT 'radar-estagios', 'Web Scraping', 4 UNION ALL
  SELECT 'radar-estagios', 'JavaScript', 5 UNION ALL
  SELECT 'radar-estagios', 'Tailwind CSS', 6 UNION ALL
  SELECT 'clinica-dra-gabriela', 'React', 1 UNION ALL
  SELECT 'clinica-dra-gabriela', 'Vite', 2 UNION ALL
  SELECT 'clinica-dra-gabriela', 'Tailwind CSS', 3 UNION ALL
  SELECT 'clinica-dra-gabriela', 'JavaScript', 4 UNION ALL
  SELECT 'tonny-cabelos', 'HTML5', 1 UNION ALL
  SELECT 'tonny-cabelos', 'CSS3', 2 UNION ALL
  SELECT 'tonny-cabelos', 'JavaScript', 3 UNION ALL
  SELECT 'tonny-cabelos', 'SEO', 4 UNION ALL
  SELECT 'projeto-locadora', 'Python', 1 UNION ALL
  SELECT 'projeto-locadora', 'JavaScript', 2 UNION ALL
  SELECT 'projeto-locadora', 'HTML5', 3 UNION ALL
  SELECT 'projeto-locadora', 'CSS3', 4 UNION ALL
  SELECT 'projeto-locadora', 'Git / GitHub', 5
) s
JOIN projects p ON p.slug = s.p
JOIN technologies t ON t.name = s.t;

INSERT INTO project_metrics (project_id, label, value, unit, metric_type, display_order)
SELECT p.id, m.label, m.value, m.unit, m.metric_type, m.ord FROM (
  SELECT 'everyfounder' AS p, 'Público-alvo' AS label, 'PMEs' AS value, NULL AS unit, 'business' AS metric_type, 1 AS ord UNION ALL
  SELECT 'everyfounder', 'Entrega', 'Mobile-first', NULL, 'technical', 2 UNION ALL
  SELECT 'everycapital', 'Perfis', 'Pessoal + Empresa', NULL, 'business', 1 UNION ALL
  SELECT 'everycapital', 'Modelo de negócio', 'Grátis + Premium', NULL, 'business', 2 UNION ALL
  SELECT 'everycapital', 'Testes automáticos', '66', NULL, 'technical', 3 UNION ALL
  SELECT 'everycapital', 'Equipe', 'Dupla', NULL, 'business', 4 UNION ALL
  SELECT 'revizai', 'Público', 'ENEM', NULL, 'business', 1 UNION ALL
  SELECT 'revizai', 'Testes automáticos', '40', NULL, 'technical', 2 UNION ALL
  SELECT 'painel-garmin', 'Atualização', '15', 'min', 'technical', 1 UNION ALL
  SELECT 'painel-garmin', 'Corpo em 3D', 'Fadiga muscular', NULL, 'technical', 2 UNION ALL
  SELECT 'jarvis', 'Áudio enviado', 'Nenhum', NULL, 'technical', 1 UNION ALL
  SELECT 'jarvis', 'Sistemas', 'Mac + Windows', NULL, 'technical', 2 UNION ALL
  SELECT 'everynutri', 'Alimentos', '608', NULL, 'technical', 1 UNION ALL
  SELECT 'everynutri', 'Fase', 'MVP', NULL, 'technical', 2 UNION ALL
  SELECT 'radar-estagios', 'Coleta', 'a cada 6', 'h', 'technical', 1 UNION ALL
  SELECT 'radar-estagios', 'Testes automáticos', '10', NULL, 'technical', 2 UNION ALL
  SELECT 'clinica-dra-gabriela', 'Cliente', 'Área médica', NULL, 'business', 1 UNION ALL
  SELECT 'clinica-dra-gabriela', 'Layout', 'Responsivo', NULL, 'technical', 2 UNION ALL
  SELECT 'tonny-cabelos', 'Objetivo', 'Agendamento', NULL, 'business', 1 UNION ALL
  SELECT 'tonny-cabelos', 'CTA', 'Sempre visível', NULL, 'technical', 2 UNION ALL
  SELECT 'projeto-locadora', 'Desconto progressivo', 'até 20', '%', 'business', 1 UNION ALL
  SELECT 'projeto-locadora', 'Interfaces', 'CLI + Web', NULL, 'technical', 2
) m
JOIN projects p ON p.slug = m.p;


-- =====================================================================
--  VIEW — entrega cada projeto com stack, categorias e métricas em JSON.
--  É ela que o script Python lê para gerar data/projects.json.
-- =====================================================================
CREATE VIEW v_portfolio_projects AS
SELECT
  p.id, p.slug, p.title, p.tagline, p.summary, p.impact,
  p.status, p.category, p.github_url, p.github_repo, p.live_url, p.cover_image,
  p.is_featured, p.featured_order,
  (SELECT JSON_ARRAYAGG(pc.category)
     FROM project_categories pc
    WHERE pc.project_id = p.id)                                   AS categories,
  (SELECT JSON_ARRAYAGG(JSON_OBJECT(
            'name',      t.name,
            'highlight', t.is_highlight,
            'order',     pt.display_order))
     FROM project_technologies pt
     JOIN technologies t ON t.id = pt.technology_id
    WHERE pt.project_id = p.id)                                   AS stack,
  (SELECT JSON_ARRAYAGG(JSON_OBJECT(
            'label', pm.label, 'value', pm.value, 'unit', pm.unit,
            'type',  pm.metric_type, 'order', pm.display_order))
     FROM project_metrics pm
    WHERE pm.project_id = p.id)                                   AS metrics
FROM projects p
WHERE p.is_published = TRUE
ORDER BY p.featured_order, p.id;
-- Obs.: JSON_ARRAYAGG não garante ordem; o campo "order" é usado pelo
-- script Python (scripts/export_projects.py) para ordenar stack e métricas.


-- =====================================================================
--  CONSULTAS ÚTEIS
-- =====================================================================
-- Projetos do filtro "Banco de Dados & Backend":
--   SELECT p.title FROM projects p
--   JOIN project_categories pc ON pc.project_id = p.id
--   WHERE pc.category = 'database' ORDER BY p.featured_order;
--
-- Tecnologias mais usadas no portfólio:
--   SELECT t.name, COUNT(*) AS projetos FROM project_technologies pt
--   JOIN technologies t ON t.id = pt.technology_id
--   GROUP BY t.name ORDER BY projetos DESC;
--
-- Payload completo:
--   SELECT * FROM v_portfolio_projects;
