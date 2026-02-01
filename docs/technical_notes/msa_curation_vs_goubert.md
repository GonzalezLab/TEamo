# Nota técnica: evaluación del MSA mostrado en la app de curación manual de TEs

## Contexto y objetivo

El objetivo de esta nota técnica es documentar la evaluación del pipeline de **MCHelper** en comparación con el procedimiento descrito en **Goubert et al.**, con el fin de decidir qué tipo de alineamiento múltiple (MSA plot) debe mostrarse en la app de curación manual de elementos transponibles (TEs).

En concreto, se evalúa si:
- el MSA devuelto por MCHelper, o
- un MSA generado tras extender individualmente cada copia respecto a un consenso (make_fasta_from_blast.sh)

proporciona la información más adecuada para la curación manual.

Todos los experimentos se realizaron usando los datos publicados en Goubert et al., que incluyen un *dummy chromosome* y una librería RM2. El consenso de interés fue `ltr-1_family-4#LTR`.

---

## Experimento 3: pipeline de Goubert et al.

Se extrajo el consenso `ltr-1_family-4#LTR` de la librería RM2 publicada y se siguió el pipeline descrito en el material suplementario de Goubert et al., usando el script `make_fasta_from_blast.sh` para generar un MSA con regiones flanqueantes.

### Resultados

- El MSA plot obtenido es prácticamente idéntico al mostrado en el artículo.
- Una revisión detallada del método revela que el pipeline descrito por Goubert et al. está orientado principalmente a la **curación manual de un alineamiento múltiple**, no a la clasificación directa de TEs.
- El procedimiento incluye:
  - eliminación de regiones flanqueantes poco conservadas,
  - eliminación de grandes INDELs,
  - descarte de copias aberrantes,
  - generación de un consenso curado.
- La clasificación posterior se realiza usando TE-Aid plots, modelos con pHMM y clustering con `cd-hit`:
  - familias: `cd-hit -c 0.8 -aS 0.8`
  - subfamilias: `cd-hit -c 0.95 -aS 0.98`
- Los autores indican que este proceso de curación del MSA puede automatizarse usando herramientas como **CIAlign**, *t-coffee* o *trimAl*.

### Conclusión parcial

El pipeline de Goubert et al. debe entenderse como un procedimiento de **curación de MSAs**, más que como un pipeline completo de anotación o clasificación de TEs.

---

## Experimento 1: RM2 + MCHelper sobre el dummy chromosome

Se ejecutó RM2 sobre el *dummy chromosome* y posteriormente MCHelper sobre la librería generada.

### Resultados

- El consenso de interés se detecta en la librería RM2 con ~99% de identidad (BLAST), pero en orientación inversa.
- Se observa una ligera discrepancia en el identificador (final multiple alignment de 5 en lugar de 6), posiblemente debida al propio comportamiento de RM2.
- Tras ejecutar MCHelper, el consenso `ltr-1_family-4` no aparece en la librería curada no redundante.
- Esto sugiere que la secuencia ha sido:
  - absorbida dentro de otra familia o subfamilia, o
  - eliminada durante el clustering con `cd-hit` aplicado por MCHelper.

---

## Experimento 2: MCHelper sobre la librería RM2 publicada

Se ejecutó MCHelper directamente sobre la librería RM2 publicada, usando el *dummy chromosome*.

### Resultados

- El consenso `ltr-1_family-4#LTR` está presente en la librería RM2 y es idéntico al usado en el experimento 3.
- El consenso también está presente en la librería curada de MCHelper, con ~99% de identidad.
- La comparación directa de los MSA plots es compleja porque:
  - el pipeline de Goubert et al. requiere una curación manual intensiva del MSA (eliminación de ~230 bp en 5’ y ~300 bp en 3’, forzando la presencia de TSDs `5' tgta … taca 3'` y eliminando grandes INDELs),
  - mientras que MCHelper devuelve consensos ya curados automáticamente.
- No obstante, se observa un motivo compatible con `tgta` alrededor de la posición 63 del consenso devuelto por MCHelper, lo que sugiere que el consenso ha sido extendido y posteriormente recortado para eliminar regiones con baja conservación.

---

## Conclusiones generales

- MCHelper automatiza de facto el pipeline de curación del MSA descrito en Goubert et al., usando CIAlign para eliminar regiones poco conservadas e INDELs y devolver consensos extendidos y ajustados.
- No parece estrictamente necesario re-extender los consensos de MCHelper usando `make_fasta_from_blast.sh`, salvo para casos específicos que requieran inspección manual detallada de las regiones flanqueantes.
- Los MSA plots (tanto los de MCHelper como los de Goubert et al.) presentan ligeras discrepancias entre:
  - el número de columnas del alineamiento y
  - la longitud final del consenso,
  debido a la presencia de gaps.
  Por tanto, las posiciones del MSA no mapean 1:1 con las posiciones del consenso.
- Para la app de curación manual se recomienda:
  - usar el consenso devuelto por MCHelper como referencia principal,
  - utilizar el MSA plot para detectar grandes INDELs o problemas de alineamiento,
  - no forzar que las TSDs coincidan exactamente con los extremos del consenso, aunque sí comprobar su presencia en familias donde estén bien definidas.

---

## Recomendación final

Para la app de curación manual de TEs, se recomienda mostrar el **MSA generado por MCHelper**, junto con su consenso asociado, sin re-extender sistemáticamente las copias mediante el pipeline de Goubert et al.
