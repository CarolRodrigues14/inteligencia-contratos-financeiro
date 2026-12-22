# Extrator de contratos (workflow 01, nó Information Extractor)

**Modelo:** Gemini 3.5 Flash Lite, temperatura 0.
**Entrada (`Text`):** `{{ $json.text }}`, o texto extraído do PDF.
**Instrução do sistema:**

```
Extraia apenas o que está escrito no contrato. Não calcule, não deduza e não invente. Se a informação não constar, deixe vazio.
```

**Atributos (From Attribute Descriptions):**

| Nome | Tipo | Obrigatório | Descrição |
|---|---|---|---|
| fornecedor | string | sim | Nome da CONTRATADA |
| categoria | string | sim | Uma de: Software, Aluguel, Internet, Manutenção, Consultoria, Segurança, Assinatura |
| objeto | string | não | Resumo do objeto em uma frase |
| valor_mensal | number | sim | Valor mensal em reais, só o número |
| vigencia_inicio | string | sim | Data inicial no formato AAAA-MM-DD |
| vigencia_fim | string | sim | Data final no formato AAAA-MM-DD |
| renovacao_automatica | boolean | sim | true só se o texto disser que renova automaticamente |
| prazo_cancelamento_dias | number | sim | Dias de aviso prévio |
| clausula_reajuste | string | sim | Texto da cláusula de reajuste, copiado do contrato |
| reajuste_max_pct | number | não | Percentual máximo de reajuste, só se houver. Se não houver, deixar vazio |
| multa_rescisao | string | sim | Texto da cláusula de multa, copiado do contrato |
