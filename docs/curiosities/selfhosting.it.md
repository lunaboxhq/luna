---
title: luna compila luna
order: 10
---

# luna compila luna

Luna è scritto in Lua e C, e contiene un compilatore C e C++. Quindi luna può compilare se stesso. Questa pagina spiega come funziona la catena, e perché luna la verifica a ogni bootstrap.

## Tre generazioni

Il primo luna ha bisogno di un compilatore, e luna non può compilarsi prima di esistere. Quindi la catena parte dall'esterno, e ogni generazione costruisce la successiva.

1. **La generazione 0** è un `luna` solo compilatore, senza Lua al suo interno, più il backend che luna collega. Normalmente è una versione di luna (il seme, fissato con la somma di controllo) più un backend che il seme costruisce dai pacchetti di Alpine e dal codice sorgente di LLVM. Da zero, è costruita in un container Docker con Alpine Linux, che costruisce il linker LLD e le parti del backend che luna collega con il compilatore del container. È l'unico passo che usa un compilatore che luna stesso non ha costruito.
2. **La generazione 1** è `./luna`, costruito con la generazione 0: `luna build` compila tutto luna, il codice Lua e i moduli `@std`. (Dalla generazione 0 di Docker non c'è nessun luna con cui eseguire `luna build`, quindi un piccolo script di shell, `scripts/gen0/frontend.sh`, compila gli stessi file.) Questo è l'eseguibile che usi.
3. **Le generazioni 2 e 3** sono costruite da luna. `./luna` costruisce la generazione 2 dagli stessi sorgenti, e la generazione 2 costruisce la generazione 3.

## La verifica del bootstrap

`luna task bootstrap` esegue i passi due e tre senza Docker e senza nessuno strumento del tuo sistema. Costruisce la generazione 2 da `./luna`, poi la generazione 3 dalla generazione 2. Confronta i due file con i loro hash SHA-256:

- Se differiscono, la compilazione fallisce con `self-hosting NOT reproducible: gen 2 != gen 3`.
- Se coincidono, stampa `fixed point: gen 2 == gen 3 byte for byte`. Poi esegue i test rapidi con la generazione 3, quindi i test verificano il compilatore prodotto dalla catena.

Il nome *punto fisso* viene dalla matematica. Un compilatore è in un punto fisso quando compilare se stesso dà di nuovo lo stesso compilatore.

## Perché la verifica conta

Se il compilatore avesse un bug che cambia il proprio output, la generazione 2 e la generazione 3 sarebbero diverse, e la verifica lo scoprirebbe. Quando coincidono, la catena mostra due cose. Luna può compilare se stesso senza nulla dall'esterno, e il suo output dipende solo dai sorgenti e dai flag.

## L'alternativa

Luna potrebbe distribuire un compilatore già compilato e costruire a partire da esso. Sarebbe più veloce, ma il primo compilatore sarebbe un file che nessuno può verificare. Luna invece costruisce la generazione 0 da sorgenti fissati, quindi ogni versione della catena è una che puoi ricostruire.

Vedi anche: [Un compilatore C dentro](compiler.md) per ciò che contiene il compilatore, e [Un solo binario](../concepts/binary.md) per il motivo per cui il binario è grande.
