-- 02 - Faturas fictícias (30 linhas) com quatro casos plantados:
-- reajuste acima do teto (TeleNet, out e nov), duplicidade (ClimaFrio CF-2026-10),
-- fatura sem contrato (Gráfica Expressa Rápido) e, pelos contratos, a renovação automática da NuvemGest.
insert into public.faturas (fornecedor, numero, competencia, valor, vencimento, descricao) values
  ('NuvemGest Sistemas Ltda.','NG-2026-08','2026-08-01',4800.00,'2026-08-10','Licenças ERP em nuvem'),
  ('NuvemGest Sistemas Ltda.','NG-2026-09','2026-09-01',4800.00,'2026-09-10','Licenças ERP em nuvem'),
  ('NuvemGest Sistemas Ltda.','NG-2026-10','2026-10-01',4800.00,'2026-10-10','Licenças ERP em nuvem'),
  ('NuvemGest Sistemas Ltda.','NG-2026-11','2026-11-01',4800.00,'2026-11-10','Licenças ERP em nuvem'),
  ('Imobiliária Cerrado Alto Ltda.','IC-2026-08','2026-08-01',18500.00,'2026-08-10','Aluguel do galpão e escritório'),
  ('Imobiliária Cerrado Alto Ltda.','IC-2026-09','2026-09-01',18500.00,'2026-09-10','Aluguel do galpão e escritório'),
  ('Imobiliária Cerrado Alto Ltda.','IC-2026-10','2026-10-01',18500.00,'2026-10-10','Aluguel do galpão e escritório'),
  ('Imobiliária Cerrado Alto Ltda.','IC-2026-11','2026-11-01',18500.00,'2026-11-10','Aluguel do galpão e escritório'),
  ('TeleNet Conecta Telecomunicações Ltda.','TN-2026-08','2026-08-01',1350.00,'2026-08-10','Internet dedicada 500 Mbps'),
  ('TeleNet Conecta Telecomunicações Ltda.','TN-2026-09','2026-09-01',1350.00,'2026-09-10','Internet dedicada 500 Mbps'),
  ('TeleNet Conecta Telecomunicações Ltda.','TN-2026-10','2026-10-01',1520.00,'2026-10-10','Internet dedicada 500 Mbps'),
  ('TeleNet Conecta Telecomunicações Ltda.','TN-2026-11','2026-11-01',1520.00,'2026-11-10','Internet dedicada 500 Mbps'),
  ('ClimaFrio Manutenções Ltda.','CF-2026-08','2026-08-01',2200.00,'2026-08-10','Manutenção preventiva de ar-condicionado'),
  ('ClimaFrio Manutenções Ltda.','CF-2026-09','2026-09-01',2200.00,'2026-09-10','Manutenção preventiva de ar-condicionado'),
  ('ClimaFrio Manutenções Ltda.','CF-2026-10','2026-10-01',2200.00,'2026-10-10','Manutenção preventiva de ar-condicionado'),
  ('ClimaFrio Manutenções Ltda.','CF-2026-10','2026-10-01',2200.00,'2026-10-10','Manutenção preventiva de ar-condicionado'),
  ('ClimaFrio Manutenções Ltda.','CF-2026-11','2026-11-01',2200.00,'2026-11-10','Manutenção preventiva de ar-condicionado'),
  ('Prisma Consultoria Tributária Ltda.','PC-2026-08','2026-08-01',6000.00,'2026-08-10','Consultoria tributária mensal'),
  ('Prisma Consultoria Tributária Ltda.','PC-2026-09','2026-09-01',6000.00,'2026-09-10','Consultoria tributária mensal'),
  ('Prisma Consultoria Tributária Ltda.','PC-2026-10','2026-10-01',6000.00,'2026-10-10','Consultoria tributária mensal'),
  ('Prisma Consultoria Tributária Ltda.','PC-2026-11','2026-11-01',6000.00,'2026-11-10','Consultoria tributária mensal'),
  ('VigiaMax Segurança Eletrônica Ltda.','VM-2026-08','2026-08-01',980.00,'2026-08-10','Monitoramento de segurança eletrônica'),
  ('VigiaMax Segurança Eletrônica Ltda.','VM-2026-09','2026-09-01',980.00,'2026-09-10','Monitoramento de segurança eletrônica'),
  ('VigiaMax Segurança Eletrônica Ltda.','VM-2026-10','2026-10-01',980.00,'2026-10-10','Monitoramento de segurança eletrônica'),
  ('VigiaMax Segurança Eletrônica Ltda.','VM-2026-11','2026-11-01',980.00,'2026-11-10','Monitoramento de segurança eletrônica'),
  ('ColabCloud Assinaturas Digitais Ltda.','CC-2026-08','2026-08-01',1150.00,'2026-08-10','Assinatura de plataforma de colaboração'),
  ('ColabCloud Assinaturas Digitais Ltda.','CC-2026-09','2026-09-01',1150.00,'2026-09-10','Assinatura de plataforma de colaboração'),
  ('ColabCloud Assinaturas Digitais Ltda.','CC-2026-10','2026-10-01',1150.00,'2026-10-10','Assinatura de plataforma de colaboração'),
  ('ColabCloud Assinaturas Digitais Ltda.','CC-2026-11','2026-11-01',1150.00,'2026-11-10','Assinatura de plataforma de colaboração'),
  ('Gráfica Expressa Rápido Ltda.','GE-2026-10-A','2026-10-01',3200.00,'2026-10-15','Impressão de material promocional');

-- Rodar DEPOIS de aprovar os 7 contratos pelo workflow 01 (vínculo pelo nome do fornecedor):
update public.faturas f
set contrato_id = c.id
from public.contratos c
where f.fornecedor = c.fornecedor
  and f.contrato_id is null;
