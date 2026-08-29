# Claves de empresas para colaboradores

Fuente: catálogo `TI_Empresas` consultado por ApiColaborador. La clave que se
debe seleccionar aparece ahora al inicio de cada opción de InventoryFront.

## Operadora Turística Hotelera

| Clave | Razón social mostrada | Plaza |
|---|---|---|
| `MNN` | OPERADORA TURISTICA HOTELERA S.A. DE C.V. | NUEVO VALLARTA |
| `OTH` | OTH | NUEVO VALLARTA |
| `MNO` | OPERADORA TURISTICA HOTELERA, SA DE CV | ACAPULCO |
| `VAC` | OPERADORA TURISTICA HOTELERA S.A. DE C.V. | ACAPULCO |
| `VPV` | OPERADORA TURISTICA HOTELERA S.A. DE C.V. | PUERTO VALLARTA |

La clave de empleado `53226` fue validada con `OTH`. No aparece con `MNN`,
aunque ambas entradas indiquen Nuevo Vallarta. Son configuraciones de nómina
distintas y no deben tratarse como equivalentes automáticamente.

## Servicios Turísticos Exclusivos

| Clave | Razón social mostrada | Plaza |
|---|---|---|
| `STE` | STE * SERVICIOS TURISTICOS EXCLUSIVOS SA DE CV | PUERTO VALLARTA |
| `NST` | SERVICIOS TURISTICOS EXCLUSIVOS S.A. DE C.V. | PUERTO VALLARTA |
| `CCC` | STE CC * SERVICIOS TURISTICOS EXCLUSIVOS SA DE CV | PUERTO VALLARTA |

La clave de empleado `5960` fue validada con `STE`.

## Regla de uso

La razón social y la plaza ayudan a localizar la empresa, pero la consulta de
nómina se resuelve por la **clave**. Si una persona no aparece, debe probarse la
clave indicada por Nómina; no se debe sustituir una clave solo porque el nombre
o la plaza sean parecidos.
