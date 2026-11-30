-- Retro - Administrativo: tabela e views de exportação do formulário Administrativo
-- Execute no Supabase: SQL Editor > New query > Run (uma única vez)

create table if not exists public.respostas_admin (
  id uuid primary key default gen_random_uuid(),
  enviado_em timestamptz not null default now(),
  respostas jsonb not null,
  inspirou_enfermeiro text,
  inspirou_tecnico text,
  inspirou_admin text
);

alter table public.respostas_admin enable row level security;

-- O colaborador (anon) só pode INSERIR. Ninguém de fora consegue ler as respostas.
drop policy if exists "anon pode inserir" on public.respostas_admin;
create policy "anon pode inserir" on public.respostas_admin
  for insert to anon with check (true);

grant insert on public.respostas_admin to anon;

-- Views para o painel do Excel (respeitam o RLS e ficam fechadas para anon/authenticated)
create or replace view public.respostas_admin_adjetivos with (security_invoker = true) as
select e.key as nome, a.adjetivo, count(*)::int as total
from public.respostas_admin r
cross join lateral jsonb_each(r.respostas) as e(key, value)
cross join lateral jsonb_array_elements_text(e.value) as a(adjetivo)
group by e.key, a.adjetivo;

create or replace view public.respostas_admin_inspiracao with (security_invoker = true) as
select categoria, nome, count(*)::int as total from (
  select 'Enfermeiro' as categoria, inspirou_enfermeiro as nome from public.respostas_admin
  union all select 'Téc. Enfermagem', inspirou_tecnico from public.respostas_admin
  union all select 'Administrativo', inspirou_admin from public.respostas_admin
) x
where nome is not null and nome <> ''
group by categoria, nome;

revoke all on public.respostas_admin_adjetivos, public.respostas_admin_inspiracao from anon, authenticated;

-- Para exportar, rode e use o botão de exportar CSV do resultado:
--   select nome, adjetivo, total from public.respostas_admin_adjetivos order by nome, total desc;
--   select categoria, nome, total from public.respostas_admin_inspiracao order by categoria, total desc;
