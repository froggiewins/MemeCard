-- Meme Card test shop: visit and interest counter.
-- Paste all of this into Supabase > SQL Editor and press Run. Running it again is safe.
--
-- How it stays safe: visitors can't read or change the table directly.
-- The page can only call four functions: count a visit, save its own clicks,
-- count a test pack, and read the totals. Each function checks what it is given.

create table if not exists public.mc_visitors (
  id          uuid primary key,
  visits      integer     not null default 0,
  first_seen  timestamptz not null default now(),
  last_seen   timestamptz not null default now(),
  want        text[]      not null default '{}',
  fav         text        not null default '',
  price       text        not null default '',
  how         text        not null default '',
  launch      boolean     not null default false,
  packs       integer     not null default 0,
  last_pack   timestamptz
);

alter table public.mc_visitors enable row level security;
revoke all on public.mc_visitors from anon, authenticated;

-- Card ids and poll answers the page is allowed to save.
create or replace function public.mc_cards() returns text[] language sql immutable as $$
  select array['doge','boyfriend','yelling','thisisfine','badluck','grumpy','success','disaster','pain','nyan']
$$;

-- Count one page view for this browser's random code, and send back its saved clicks.
create or replace function public.mc_visit(vid uuid)
returns json language plpgsql security definer set search_path = public as $$
declare r public.mc_visitors;
begin
  insert into mc_visitors (id, visits) values (vid, 1)
  on conflict (id) do update
    set visits = mc_visitors.visits + case when mc_visitors.last_seen < now() - interval '3 seconds' then 1 else 0 end,
        last_seen = now()
  returning * into r;
  return json_build_object('visits', r.visits, 'want', r.want, 'fav', r.fav,
    'price', r.price, 'how', r.how, 'launch', r.launch, 'packs', r.packs);
end $$;

-- Save this browser's clicks: "I'd buy this", favourite, price, how to buy, launch.
create or replace function public.mc_save(vid uuid, p_want text[], p_fav text, p_price text, p_how text, p_launch boolean)
returns void language plpgsql security definer set search_path = public as $$
begin
  update mc_visitors set
    want   = coalesce((select array_agg(distinct w) from unnest(coalesce(p_want, '{}')) w where w = any (mc_cards())), '{}'),
    fav    = case when p_fav = any (mc_cards()) then p_fav else '' end,
    price  = case when p_price in ('p5','p10','p15','p20','none') then p_price else '' end,
    how    = case when p_how in ('packs','singles','both') then p_how else '' end,
    launch = coalesce(p_launch, false),
    last_seen = now()
  where id = vid;
end $$;

-- Count one free test pack (at most one a second per browser).
create or replace function public.mc_pack(vid uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  update mc_visitors set packs = packs + 1, last_pack = now(), last_seen = now()
  where id = vid and (last_pack is null or last_pack < now() - interval '1 second');
end $$;

-- Totals only. Nobody can read single visitors.
create or replace function public.mc_totals()
returns json language sql security definer set search_path = public as $$
  select json_build_object(
    'views',  coalesce(sum(visits), 0),
    'people', count(*),
    'launch', count(*) filter (where launch),
    'packs',  coalesce(sum(packs), 0),
    'wants',  coalesce(sum(cardinality(want)), 0),
    'last',   max(last_seen),
    'want',  (select coalesce(json_object_agg(k, n), '{}'::json) from (select w k, count(*) n from mc_visitors, unnest(want) w group by w) a),
    'fav',   (select coalesce(json_object_agg(fav, n), '{}'::json) from (select fav, count(*) n from mc_visitors where fav <> '' group by fav) b),
    'price', (select coalesce(json_object_agg(price, n), '{}'::json) from (select price, count(*) n from mc_visitors where price <> '' group by price) c),
    'how',   (select coalesce(json_object_agg(how, n), '{}'::json) from (select how, count(*) n from mc_visitors where how <> '' group by how) d)
  ) from mc_visitors
$$;

revoke all on function public.mc_visit(uuid), public.mc_save(uuid, text[], text, text, text, boolean),
  public.mc_pack(uuid), public.mc_totals() from public;
grant execute on function public.mc_visit(uuid), public.mc_save(uuid, text[], text, text, text, boolean),
  public.mc_pack(uuid), public.mc_totals() to anon, authenticated;
