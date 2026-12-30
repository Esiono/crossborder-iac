# Legal context

**This is not legal advice.** The author is not a lawyer. Ask one before
relying on anything here.

How this document is written:

- Every statement about what a law or regulation says cites the official text
  by article. No secondary website is used as a source for what the law says.
- Each source was opened on the date shown in [Sources](#sources), and each
  quoted phrase was compared with the text on that date.
- A paragraph marked **Author's reading** is an interpretation, not something
  the text says in those words.
- [What could not be confirmed](#what-could-not-be-confirmed) lists the gaps.

## Short version

- The rules in this repository are a **company data-placement policy**. The
  LFPDPPP, Mexico's data protection law for the private sector, does not
  require them.
- None of the 64 articles of the LFPDPPP requires personal data to be stored
  or processed in Mexico, and none mentions replication or networks.
- The law's definition of "transfer" leaves out a communication to the
  company's own processor (Art. 2-XX).
- [ADR-004](adr/ADR-004-rules-are-company-policy.md) records the decision to
  treat the rules as company policy.

## What this repository enforces

A fictional company that runs on Azure in Mexico and the United States has
decided where its data may live. The policy in
`policies/storage_residency.rego` checks every Terraform plan against that
decision.

| ID | Rule |
|---|---|
| XB-001 | Resources are created only in `mexicocentral` or `eastus2`. |
| XB-002 | Data classified as personal is kept only in `mexicocentral`. |
| XB-003 | Resources that hold data carry a `data_classification` tag. |
| XB-004 | Storage replication keeps every copy in the account's own region. |
| XB-005 | Storage cross-tenant replication is off. |
| XB-006 | VNet peering is denied. |
| XB-007 | Only resource types the policy knows how to check are allowed. |
| XB-008 | The input must be a Terraform plan. |

Passing these checks shows only that a plan follows the company's own rules.
It says nothing about compliance with a law.

## What the LFPDPPP says

Text read: Ley Federal de Protección de Datos Personales en Posesión de los
Particulares, "Nueva Ley publicada en el Diario Oficial de la Federación el
20 de marzo de 2025", "Última reforma publicada DOF 14-11-2025". Its last
article is Art. 64.

### No article on where data is stored

The 64 articles were searched for these words: réplica / replicación, redes,
nube, región, residencia, localización, "nivel adecuado", centro de datos,
país, frontera. None of them appears in a rule about where data is stored or
about network connections. "Territorio" appears twice:

- Art. 1: the law applies "en todo el territorio nacional".
- Art. 2-XX: a transfer is a communication "dentro o fuera del territorio
  mexicano".

### Transfers

- **Art. 2-XX** defines a transfer: "Toda comunicación de datos personales
  dentro o fuera del territorio mexicano, realizada a persona distinta de la
  titular, del responsable o de la persona encargada del tratamiento."
- **Art. 2-XII** defines the processor: "Persona física o jurídica que sola o
  conjuntamente con otras trate datos personales por cuenta del responsable".
- **Art. 35**: when the controller intends to transfer personal data "a
  terceros nacionales o extranjeros, distintos de la persona encargada", it
  must give them the privacy notice and the purposes the data subject agreed
  to.
- **Art. 36** lists seven cases in which national or international transfers
  "podrán llevarse a cabo sin el consentimiento de la persona titular".
  Fraction III covers a transfer to companies of the same group as the
  controller "que opere bajo los mismos procesos y políticas internas".

### Security duty

- **Art. 18**: every controller must establish and maintain "medidas de
  seguridad administrativas, técnicas y físicas" to protect personal data
  against damage, loss, alteration, destruction or unauthorized use, access
  or processing.

### Infractions and fines

- **Art. 58** lists nineteen infractions. Among them:
  - X: transferring data to third parties without giving them the privacy
    notice.
  - XI: "Vulnerar la seguridad de bases de datos, locales, programas o
    equipos, cuando resulte imputable al responsable".
  - XII: a transfer outside the cases the law permits.
  - XIII: collecting or transferring data without express consent where it
    is required.
- **Art. 59** sets the sanctions:
  - Fraction I: a warning, for Art. 58-I.
  - Fraction II: a fine of 100 to 160,000 UMA, for Art. 58-II to VII.
  - Fraction III: a fine of 200 to 320,000 UMA, for Art. 58-VIII to XVIII.
  - Fraction IV: an additional fine of 100 to 320,000 UMA when infractions
    persist.
  - Last paragraph: for sensitive data the sanctions "podrán incrementarse
    hasta por dos veces".
- The daily UMA in force from 1 February 2026 is 117.31 pesos (INEGI, press
  release 1/26). 320,000 × 117.31 = 37,539,200 pesos.

### Crimes

- **Art. 62**: three months to three years of prison for whoever, "estando
  autorizado para tratar datos personales, con ánimo de lucro, provoque una
  vulneración de seguridad a las bases de datos bajo su custodia".
- **Art. 63**: six months to five years for whoever, "con el fin de alcanzar
  un lucro indebido, trate datos personales mediante el engaño".
- **Art. 64**: the penalties double for sensitive personal data.

### The regulation

Text read: Reglamento de la Ley Federal de Protección de Datos Personales en
Posesión de los Particulares, "Nuevo Reglamento DOF 21-12-2011". It was
written for the 2010 law.

- **Art. 2-IX** defines "remisión": "La comunicación de datos personales
  entre el responsable y el encargado, dentro o fuera del territorio
  mexicano".
- **Art. 53**: "Las remisiones nacionales e internacionales de datos
  personales entre un responsable y un encargado no requerirán ser
  informadas al titular ni contar con su consentimiento."
- **Art. 52** covers "cómputo en la nube" contracted on general terms. The
  controller may only use services whose provider meets a list of conditions:
  data protection policies, disclosure of subcontracting, no claim of
  ownership over the information, confidentiality, security measures,
  deletion at the end of the service, and access control. None of the
  conditions is about the location of the data.

### Author's reading

These three points are interpretation. The texts do not say them in these
words.

- A cloud provider that hosts a company's data on the company's behalf fits
  the definition of processor in Art. 2-XII. Art. 52 of the regulation sits
  between the articles on the processor (Arts. 49 to 51) and on remisiones
  (Art. 53), but it does not itself call the cloud provider a processor.
- A copy of data in another region of the company's own cloud account is not
  a communication to a third party, so it is not a transfer under Art. 2-XX.
- Arts. 62 and 63 both require a profit motive, and Art. 63 also requires
  deception. Read literally, neither describes an accidental
  misconfiguration.

## Why a company might adopt these rules anyway

- It can give one answer when a customer, an auditor or a regulator asks where
  the data is.
- Contracts with customers sometimes promise a location.
- Fewer copies in fewer places means fewer places to secure.
- Some sectors have their own rules about where systems run. The next section
  gives one example.

These are business reasons. A different company could reasonably choose
differently.

## One example: e-money institutions

This repository **does not implement these rules**. They are here only to
show that some companies have rules about where systems run that do not come
from the privacy law.

**The provisions.** Text read: the general provisions for e-money
institutions (instituciones de fondos de pago electrónico) issued jointly by
Banco de México and the CNBV, as published in the Diario Oficial on 28
January 2021. Later amendments were not checked, so the articles below may
have changed.

- **Art. 44**: these institutions need authorization from Banco de México and
  the CNBV to contract a third party that stores or processes personal or
  sensitive customer information with access privileges (fraction I),
  performs accounting or treasury processes abroad (II), or is the primary
  provider of a service whose interruption would prevent them from issuing,
  managing, redeeming or transmitting e-money (III).
- **Art. 49** lists what the institution must attach to the request:
  - **III c)**: the full address of the place where each service is
    performed and of the primary and secondary data centres.
  - **IV**: the mechanisms that let the institution keep under its custody,
    on its own or a third party's infrastructure "en territorio nacional",
    detailed records of all operations and its accounting records.
  - **VIII**: for services performed wholly or partly outside national
    territory, documents showing that the third parties reside in countries
    whose law protects personal data, or that have relevant agreements with
    Mexico.
- **Art. 50** applies to institutions above the size thresholds in that
  article whose primary cloud provider could be interrupted by the order of
  a foreign authority. They must have one of three contingency mechanisms: a
  secondary cloud provider under a different jurisdiction and different
  control (I), their own infrastructure in a different territory (II), or
  another mechanism authorized by both regulators (III). The same article
  keeps their right to contract cloud services from providers "del país o
  del exterior, con instalaciones informáticas ubicadas dentro o fuera del
  territorio nacional".

**The law behind them.** Art. 54 of the Ley para Regular las Instituciones
de Tecnología Financiera (text with last reform DOF 14-11-2025): financial
technology institutions may agree with third parties "localizados en el
territorio nacional o el extranjero" on the services needed for their
operation, under general provisions that, for e-money institutions, the CNBV
issues jointly with Banco de México. Those provisions may say which services
need authorization.

**Author's reading.** In the texts read, these rules are addressed to e-money
institutions, not to companies in general. They ask for authorization,
records and, for the largest institutions, a contingency mechanism. They do
not ban foreign cloud services. The one requirement found that something
stay in Mexico is the copy of records in Art. 49-IV.

## What could not be confirmed

- **The rules for banks.** This document says nothing about them. The only
  official copy of the CNBV's provisions for banks that could be opened was
  out of date, and the CNBV website failed TLS certificate verification from
  the author's machine on 29 December 2026 and was not opened.
- **Amendments to the e-money provisions after 28 January 2021.** Only the
  original publication was read. The articles cited above may have been
  amended or renumbered since.
- **The CNBV provisions for crowdfunding institutions.** Not read.
- **Banco de México circulars** other than the joint provisions. Not
  reviewed.
- **The status of the regulation.** The text read is from 2011 and refers to
  the 2010 law. Whether a new regulation has been issued for the 2025 law,
  and how far the 2011 one still applies, was not confirmed.
- **Whether a particular cloud provider is a processor.** That depends on the
  contract and the facts. See "Author's reading".
- **The sanction for Art. 58-XIX** (any other breach of the controller's
  obligations). Art. 59 does not assign that fraction to a fine bracket.
- **Trade agreements** (USMCA / T-MEC). Not checked.
- **How the authorities apply any of this.** Not researched.

## Sources

Each link was opened and its text compared with the statements above on the
date in the "Checked" column.

| Text | Version read | Checked | Link |
|---|---|---|---|
| LFPDPPP | New law DOF 20-03-2025; last reform DOF 14-11-2025 | 2026-12-29 | <https://www.diputados.gob.mx/LeyesBiblio/pdf/LFPDPPP.pdf> |
| Reglamento de la LFPDPPP | DOF 21-12-2011 | 2026-12-29 | <https://www.diputados.gob.mx/LeyesBiblio/regley/Reg_LFPDPPP.pdf> |
| UMA value | INEGI press release 1/26, 8 January 2026 | 2026-12-29 | <https://www.inegi.org.mx/contenidos/saladeprensa/boletines/2026/uma/uma2026.pdf> |
| Ley para Regular las Instituciones de Tecnología Financiera | Last reform DOF 14-11-2025 | 2026-12-29 | <https://www.diputados.gob.mx/LeyesBiblio/pdf/LRITF.pdf> |
| Joint Banco de México and CNBV provisions for e-money institutions | As published DOF 28-01-2021 (copy on banxico.org.mx); later amendments not checked | 2026-12-29 | <https://www.banxico.org.mx/marco-normativo/normativa-emitida-por-el-banco-de-mexico/reglas-conjuntas-instituciones-de-fondos-de-pago-e/%7BADF42F57-E748-2DBE-AAA2-1988AA7A29FE%7D.pdf> |
