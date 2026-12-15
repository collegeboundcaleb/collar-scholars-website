insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('sitter-sheets', 'sitter-sheets', false, 5242880, array['application/pdf'])
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

create policy "Assigned Raisers and Masters can read sitter sheets"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'sitter-sheets'
    and name ~ '^[0-9a-f-]{36}/sitter-sheet[.]pdf$'
    and (
      (select public.current_app_role()) = 'master'
      or (
        (select public.current_app_role()) = 'raiser'
        and exists (
          select 1
          from public.dog_raisers dr
          where dr.dog_id::text = (storage.foldername(name))[1]
            and dr.user_id = (select auth.uid())
        )
      )
    )
  );

create policy "Assigned Raisers and Masters can upload sitter sheets"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'sitter-sheets'
    and name ~ '^[0-9a-f-]{36}/sitter-sheet[.]pdf$'
    and (
      (select public.current_app_role()) = 'master'
      or (
        (select public.current_app_role()) = 'raiser'
        and exists (
          select 1
          from public.dog_raisers dr
          where dr.dog_id::text = (storage.foldername(name))[1]
            and dr.user_id = (select auth.uid())
        )
      )
    )
  );

create policy "Assigned Raisers and Masters can replace sitter sheets"
  on storage.objects for update to authenticated
  using (
    bucket_id = 'sitter-sheets'
    and name ~ '^[0-9a-f-]{36}/sitter-sheet[.]pdf$'
    and (
      (select public.current_app_role()) = 'master'
      or (
        (select public.current_app_role()) = 'raiser'
        and exists (
          select 1
          from public.dog_raisers dr
          where dr.dog_id::text = (storage.foldername(name))[1]
            and dr.user_id = (select auth.uid())
        )
      )
    )
  )
  with check (
    bucket_id = 'sitter-sheets'
    and name ~ '^[0-9a-f-]{36}/sitter-sheet[.]pdf$'
    and (
      (select public.current_app_role()) = 'master'
      or (
        (select public.current_app_role()) = 'raiser'
        and exists (
          select 1
          from public.dog_raisers dr
          where dr.dog_id::text = (storage.foldername(name))[1]
            and dr.user_id = (select auth.uid())
        )
      )
    )
  );

create policy "Assigned Raisers and Masters can delete sitter sheets"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'sitter-sheets'
    and name ~ '^[0-9a-f-]{36}/sitter-sheet[.]pdf$'
    and (
      (select public.current_app_role()) = 'master'
      or (
        (select public.current_app_role()) = 'raiser'
        and exists (
          select 1
          from public.dog_raisers dr
          where dr.dog_id::text = (storage.foldername(name))[1]
            and dr.user_id = (select auth.uid())
        )
      )
    )
  );
