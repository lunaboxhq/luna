---
title: Luna se construiește singură
order: 10
---

# Luna se construiește singură

Luna este scrisă în Lua și C, iar în interior conține un compilator C și C++. Deci luna se poate construi singură. Această pagină explică cum funcționează lanțul și de ce luna îl verifică la fiecare bootstrap.

## Trei generații

Prima lună are nevoie de un compilator, iar luna nu se poate compila pe sine înainte să existe. Deci lanțul pornește din afară, iar fiecare generație construiește următoarea.

1. **Generația 0** este un `luna` care conține doar compilatorul, fără Lua, și backend-ul pe care îl leagă luna. În mod obișnuit este o versiune a lunii (sămânța, fixată prin sumă de control), plus un backend pe care sămânța îl construiește din pachetele Alpine și din codul sursă LLVM. De la zero, se construiește într-un container Docker cu Alpine Linux, care construiește linkerul LLD și părțile backend-ului pe care le leagă luna cu compilatorul containerului. Acesta este singurul pas care folosește un compilator pe care luna însăși nu l-a construit.
2. **Generația 1** este `./luna`, construit cu generația 0: `luna build` compilează întreaga lună, codul Lua și modulele `@std`. (Din generația 0 a Docker-ului nu există o lună cu care să rulezi `luna build`, deci un mic script de shell, `scripts/gen0/frontend.sh`, compilează aceleași fișiere.) Acesta este executabilul pe care îl folosești.
3. **Generațiile 2 și 3** sunt construite de luna. `./luna` construiește generația 2 din aceleași surse, iar generația 2 construiește generația 3.

## Verificarea de bootstrap

`luna task bootstrap` rulează pașii doi și trei fără Docker și fără nicio unealtă din sistemul tău. Construiește generația 2 din `./luna`, apoi generația 3 din generația 2. Compară cele două fișiere după hash-urile lor SHA-256:

- Dacă diferă, construirea eșuează cu `self-hosting NOT reproducible: gen 2 != gen 3`.
- Dacă se potrivesc, afișează `fixed point: gen 2 == gen 3 byte for byte`. Apoi rulează testele rapide cu generația 3, deci testele verifică compilatorul pe care l-a produs lanțul.

Numele *punct fix* vine din matematică. Un compilator este într-un punct fix când compilarea lui însuși dă din nou același compilator.

## De ce contează verificarea

Dacă compilatorul ar avea o eroare care schimbă propriul rezultat, generațiile 2 și 3 ar diferi, iar verificarea ar prinde-o. Când se potrivesc, lanțul arată două lucruri. Luna se poate construi singură fără nimic din afară, iar rezultatul ei depinde doar de surse și de opțiuni.

## Alternativa

Luna ar putea livra un compilator precompilat și ar putea construi din el. Asta ar fi mai rapid, dar primul compilator ar fi un fișier pe care nu îl poate verifica nimeni. În schimb, luna construiește generația 0 din surse fixate, deci fiecare versiune a lanțului poate fi reconstruită de tine.

Vezi și: [Un compilator C în interior](compiler.md) pentru ce conține compilatorul și [Un singur binar](../concepts/binary.md) pentru motivul pentru care binarul este mare.
