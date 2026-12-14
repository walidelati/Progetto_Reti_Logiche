# Memoria FIFO in VHDL

Prova finale di **Reti Logiche** al Politecnico di Milano (A.A. 2025/2026).

Una memoria **FIFO** (First-In First-Out) su RAM circolare a 8 posizioni da 8 bit, descritta in VHDL e verificata in simulazione con Xilinx Vivado.

## Funzionalità

- `PUSH` e `POP`, anche nello **stesso ciclo di clock**
- **RESET** asincrono e **CLEAR** sincrono
- flag di stato `ISEMPTY` e `ISFULL`
- segnali di errore `PUSHERROR` (scrittura su coda piena) e `POPERROR` (lettura da coda vuota)

## Architettura

- `half_adder`: componente combinatorio elementare
- `ptr_incrementer`: incremento dei puntatori di lettura e scrittura con 3 half adder in cascata; il riporto finale viene scartato, così il puntatore torna da 7 a 0 senza logica aggiuntiva
- `fifo_memory` (top level): RAM, puntatori e logica di controllo; un registro `last_op_push` distingue coda piena e coda vuota quando i due puntatori coincidono

## Verifica

Testbench per ogni modulo (approccio bottom-up), in simulazione **funzionale** e **temporale post-implementazione**: incremento e riavvolgimento dei puntatori, riempimento e svuotamento completi, operazioni simultanee ed errori.

## File

```
progetto.srcs/sources_1/imports/MEMORY.vhd            entità top level
progetto.srcs/sources_1/imports/fifo_components.vhd   half_adder e ptr_incrementer
progetto.srcs/sim_1/imports/tb_MEMORY.vhd             testbench
progetto.srcs/constrs_1/imports/timing.xdc            vincoli di clock
```
