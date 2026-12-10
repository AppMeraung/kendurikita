-- Account deletion (App Store 5.1.1v): auth.admin.deleteUser failed with a foreign key error for any user
-- who had sent a message, review, lead, report, referral or invite, or whose event/vendor had invoices,
-- payments or quotations, because those keys had no ON DELETE rule (NO ACTION) and blocked the cascade.
-- Nullable references keep the row and drop the link; required ones go with their parent. Idempotent.
do $$
declare r record;
begin
  for r in
    select c.conname, c.conrelid::regclass as tbl, a.attname as col, c.confrelid::regclass as ref, fa.attname as refcol, a.attnotnull as required
    from pg_constraint c
    join pg_class t on t.oid = c.conrelid
    join pg_namespace n on n.oid = t.relnamespace
    join pg_attribute a on a.attrelid = c.conrelid and a.attnum = c.conkey[1]
    join pg_attribute fa on fa.attrelid = c.confrelid and fa.attnum = c.confkey[1]
    where c.contype = 'f' and n.nspname = 'kendurikita' and c.confdeltype = 'a' and array_length(c.conkey, 1) = 1
  loop
    execute format('alter table %s drop constraint %I', r.tbl, r.conname);
    execute format('alter table %s add constraint %I foreign key (%I) references %s(%I) on delete %s',
      r.tbl, r.conname, r.col, r.ref, r.refcol, case when r.required then 'cascade' else 'set null' end);
  end loop;
end $$;
