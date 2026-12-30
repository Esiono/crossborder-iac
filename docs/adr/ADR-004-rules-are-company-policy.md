# ADR-004: The Rules Are a Company Policy, Not a Legal Requirement

**Date:** 2026-12-29  
**Status:** Accepted  
**Deciders:** Eduardo Siono  

## Context

The project checks Terraform plans for where resources and data are placed.
Rules like these need a stated basis, because people act on the reason a
check gives when it fails.

Mexico's data protection law for the private sector (LFPDPPP) does not
provide one:

- None of its 64 articles requires personal data to be stored or processed in
  Mexico, and none mentions replication or networks.
- Art. 2-XX defines a transfer as a communication to a person other than the
  data subject, the controller or the processor.
- Art. 35 is about giving the privacy notice to the third parties that
  receive a transfer.
- Art. 36 lists cases in which transfers may be made without the data
  subject's consent.

Author's reading, not the words of the text: a copy of data in another region
of the company's own cloud account is not a communication to a third party,
so it is not a transfer under Art. 2-XX.

A company can still have good reasons to decide where its data lives, such as
a promise made to customers. The quotations, sources and dates checked are in
[docs/legal-context.md](../legal-context.md).

## Decision

1. **The rules are a company data-placement policy.** The scenario is a
   company that has decided where its data may live. The repository shows how
   to enforce that decision on every pull request.
2. **Rules have project IDs, XB-001 to XB-008.** Violation messages, module
   comments and validation messages cite those IDs. Nothing in code cites an
   article of law.
3. **Legal context lives in one document**, `docs/legal-context.md`, with
   sources, the date they were read, what could not be confirmed, and a
   statement that it is not legal advice.
4. **No tag claims legal compliance.** A tag cannot certify it.

## Consequences

**Positive:**
- The repository claims only what the code does: it checks a plan against a
  placement policy.
- A reader can check the legal statements against linked sources.
- The policy can be discussed on its merits as a company choice.

**Negative:**
- No law requires these rules, so a company has to decide that it wants them.
- The rule IDs are local to this project and mean nothing outside it.
