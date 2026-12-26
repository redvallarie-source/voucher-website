-- Add voucher recipients without changing existing claims.
insert into public.eligible (name_key, name) values
  (public.nk('强清岚'), '强清岚'),
  (public.nk('換娃淋'), '換娃淋'),
  (public.nk('姿涵'), '姿涵'),
  (public.nk('shangtel malwandla hlungwane'), 'shangtel malwandla hlungwane'),
  (public.nk('livhuwani masindi'), 'livhuwani masindi'),
  (public.nk('kevin.g'), 'kevin.g'),
  (public.nk('febri'), 'febri'),
  (public.nk('febrianto'), 'febrianto'),
  (public.nk('hanni'), 'hanni'),
  (public.nk('titus'), 'titus'),
  (public.nk('Audy'), 'Audy'),
  (public.nk('廖晨宇'), '廖晨宇'),
  (public.nk('Andile princess'), 'Andile princess'),
  (public.nk('侯惠娟'), '侯惠娟'),
  (public.nk('gween'), 'gween'),
  (public.nk('teddy'), 'teddy'),
  (public.nk('venny'), 'venny')
on conflict (name_key) do nothing;
