# CrossBorder-IaC

🇺🇸 [Read this in English](README.md)

**Una verificación en los pull requests que falla cuando un cambio de Terraform colocaría o copiaría datos fuera de las regiones de Azure que una empresa ha aprobado.**

El ejemplo es una empresa ficticia que opera en Azure en México y Estados Unidos. Su política: los recursos viven solo en Mexico Central o East US 2, y los datos personales viven solo en Mexico Central.

Esta es una implementación de referencia. Se ha validado con `terraform plan` y pruebas de la política, pero no se ha desplegado de extremo a extremo.

## Pruébalo sin una cuenta de Azure

Necesitas Git, Bash y [Conftest](https://www.conftest.dev/install/) (CI usa la versión 0.71.1).

```bash
git clone https://github.com/Esiono/crossborder-iac.git
cd crossborder-iac
./tests/run-policy-tests.sh
```

El script revisa planes de Terraform de ejemplo contra la política y termina con:

```text
PASSED: 5 compliant and 19 noncompliant fixture(s) behaved as expected.
```

Para ver una violación, prueba un plan que pone datos personales en Estados Unidos:

```bash
conftest test tests/fixtures/noncompliant/personal_data_outside_mexico.json
```

Falla, como se espera:

```text
FAIL - tests/fixtures/noncompliant/personal_data_outside_mexico.json - crossborder.storage - XB-002: Resource 'module.storage.azurerm_storage_account.main' is tagged data_classification = personal and is in region 'eastus2'. Personal data may only be kept in mexicocentral.
```

## Cómo funciona

1. **Los módulos de Terraform** para almacenamiento, Key Vault, red y registros (logs) aceptan solo las dos regiones aprobadas.
2. **GitHub Actions** ejecuta `terraform plan` para ambos entornos en los pull requests que cambian el código de Terraform, la política o las pruebas.
3. **Conftest** revisa cada plan contra la [política OPA](policies/storage_residency.rego). Cualquier violación hace fallar la verificación.
4. **Checkov** analiza el código en busca de problemas generales de seguridad.

## Reglas

| ID | Regla |
|---|---|
| XB-001 | Recursos solo en `mexicocentral` o `eastus2` |
| XB-002 | Datos personales solo en `mexicocentral` |
| XB-003 | Los recursos que guardan datos deben tener la etiqueta `data_classification` |
| XB-004 | La replicación de almacenamiento se queda en una sola región (LRS o ZRS) |
| XB-005 | Sin replicación de almacenamiento entre tenants |
| XB-006 | Sin VNet peering |
| XB-007 | Solo tipos de recurso revisados |
| XB-008 | La entrada debe ser un plan de Terraform |

Un valor que falta en el plan se rechaza, porque la verificación no puede revisarlo.

## Por qué una empresa querría esto

Una empresa puede prometer a sus clientes dónde se guardan sus datos. Una sola línea de Terraform modificada puede romper esa promesa. Esta verificación lo detecta durante la revisión.

Estas reglas son una política de la empresa, no un requisito legal. La ley mexicana de protección de datos (LFPDPPP) no exige que los datos permanezcan en México. [ADR-004](docs/adr/ADR-004-rules-are-company-policy.md) explica el razonamiento, y el [contexto legal](docs/legal-context.md) cita el texto oficial. Esto no es asesoría legal.

## Límites

- **La verificación confía en la etiqueta.** Datos personales etiquetados como `non-personal` pasan.
- **Solo ve planes de Terraform.** Azure Policy, que podría bloquear cambios hechos en el portal, está [planeado pero no construido](docs/adr/ADR-002-dual-enforcement-opa-azure-policy.md).
- **No se ha desplegado de extremo a extremo.** Al desplegarlo pueden aparecer problemas que un plan no muestra.
- **El estado es local.** CI ejecuta el plan, pero nunca aplica los cambios ([ADR-001](docs/adr/ADR-001-local-state-backend.md)).
- **Una verificación fallida bloquea un merge solo si** el repositorio de GitHub exige esa verificación.

## Nota de diseño: por qué la política lee todos los niveles de módulos

En un plan de Terraform, los recursos de un módulo quedan anidados dentro de `child_modules`, y un módulo puede llamar a otros módulos. Aquí cada entorno crea su almacenamiento, Key Vault, red y registros mediante módulos, así que una política que leyera solo los recursos de nivel superior no los vería. Esta recorre el árbol completo.

La fixture [`storage_all_violations_in_module.json`](tests/fixtures/noncompliant/storage_all_violations_in_module.json) prueba esto: una cuenta de almacenamiento dentro de un módulo con cuatro violaciones. [`violation_in_nested_module.json`](tests/fixtures/noncompliant/violation_in_nested_module.json) hace lo mismo dos niveles de módulo más abajo.

## Estructura del repositorio

- `modules/`: cuatro módulos de Terraform
- `environments/`: Mexico Central y East US 2
- `policies/`: las reglas OPA
- `tests/`: planes de ejemplo y el script de pruebas
- `docs/`: registros de decisiones y contexto legal

## Autor

**Eduardo Ayala Siono** · Mexicali, México · Inglés y español

9+ años de experiencia en calidad de datos. [LinkedIn](https://linkedin.com/in/eduardosiono)

[Licencia MIT](LICENSE)
