delete from public.portal_links
where url like 'https://example.invalid/private-resource'
   or url like 'https://example.invalid/private-resource'
   or url like 'https://example.invalid/private-resource'
   or url like 'https://docs.google.com/document/d/%/edit%'
   or url like 'https://example.invalid/private-resource'
   or url like 'https://example.invalid/private-resource';
