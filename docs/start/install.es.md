---
title: Instala luna
order: 10
---

# Instala luna

Al terminar tendrás un ejecutable `luna`, y `luna --version` imprime su versión. La versión actual es **Lucero** (0.2.3), la primera beta. Luna se ejecuta en Linux (amd64, arm64 y riscv64), macOS (Apple silicon e Intel) y Windows (amd64, Windows 10 versión 1903 o posterior), y compila programas para más sistemas, como dice [Targets](#targets).

Hay tres formas: el instalador, un archivo de la versión que descargas tú mismo o una compilación desde el código fuente.

## Usa el instalador

El instalador descarga la versión, la comprueba con el `SHA256SUMS` de la versión, la descomprime en un solo directorio y no cambia nada más de tu equipo. Nunca edita los archivos de tu shell: imprime la línea para tu `PATH` (en Windows, antes pregunta).

En Linux y macOS:

```sh
curl -fsSL https://lunabox.org/install.sh | sh
```

En Windows, en PowerShell:

```powershell
irm https://lunabox.org/install.ps1 | iex
```

luna va a `$HOME/.luna` (`%USERPROFILE%\.luna` en Windows). Dentro de ese prefijo, `versions/<version>/` contiene `luna` y su `lib/`, y `bin/luna` es un enlace a él (en Windows, `current` es una unión de directorios hacia la versión, y `current` es lo que va en tu `PATH`). Luna también guarda su caché ahí, en `versions/<version>/cache`, así que quitar una versión elimina también su caché (`LUNA_CACHE_DIR` la pone en otro sitio; una instalación de solo lectura usa `~/.cache/luna`). Añade al `PATH` el directorio que te indique, abre una terminal nueva y comprueba la versión:

```sh
luna --version
```

```text
luna 0.2.3 Lucero (<commit>)
```

Los dos instaladores aceptan las mismas dos opciones. Cada una también lee una variable de entorno, que la opción sustituye.

| Opción | Variable | Significado |
|---|---|---|
| `--prefix DIR` (Windows: `-Prefix DIR`) | `LUNA_HOME` | Dónde va luna. Por defecto es `$HOME/.luna`. |
| `--version V` (Windows: `-Version V`) | `LUNA_VERSION` | La versión a instalar, como `0.2.3`. Por defecto es la última. |

Las opciones llegan al script después de `sh -s --`:

```sh
curl -fsSL https://lunabox.org/install.sh | sh -s -- --prefix ~/tools/luna --version 0.2.3
```

En Windows, pasa las opciones al script como un bloque de script. `-AddToPath` añade luna a tu `PATH` de usuario sin preguntar, y `-NoPath` nunca lo toca:

```powershell
& ([scriptblock]::Create((irm https://lunabox.org/install.ps1))) -Prefix D:\luna -Version 0.2.3 -NoPath
```

El instalador de Unix necesita `curl` o `wget`, `tar`, `gzip` y `sha256sum` o `shasum`, y los comprueba antes de descargar nada. Elige el archivo de tu sistema y arquitectura. Ejecútalo otra vez para actualizar: instala la versión nueva, apunta `bin/luna` a ella y elimina la anterior.

## Descarga un archivo

Cada versión tiene dos archivos por sistema, y `SHA256SUMS` con sus sumas de comprobación. Los archivos de 0.2.3 son:

| Sistema | Archivo |
|---|---|
| Linux | `luna-0.2.3-linux-amd64.tar.gz`, `luna-0.2.3-linux-arm64.tar.gz`, `luna-0.2.3-linux-rv64.tar.gz` |
| macOS | `luna-0.2.3-macos-arm64.tar.gz`, `luna-0.2.3-macos-amd64.tar.gz` |
| Windows | `luna-0.2.3-windows-amd64.zip` |

Están en la [página de versiones](https://github.com/lunaboxhq/luna/releases/tag/v0.2.3). Cada uno contiene un directorio con `luna` (`luna.exe` en Windows), su `lib/` (los bundles de targets del compilador, `@std`, el servidor de lenguaje y la documentación de luna, que sirve `luna --tour`) y el `LICENSE`.

El archivo de arriba es el que hay que descargar. El mismo nombre con `-selfhost` antes de la extensión (`luna-0.2.3-linux-amd64-selfhost.tar.gz`) contiene los mismos archivos más `lib/luna/host/`, el backend con el que se enlaza luna. Nada de lo que ejecutas lee ese directorio, y ocupa más de la mitad del tamaño, así que solo necesitas ese archivo para [compilar luna](#compila-desde-el-código-fuente) tú mismo desde una versión sin red. Los instaladores usan el primero.

1. Descarga el archivo de tu equipo y el archivo con las sumas de comprobación. Cambia el nombre del archivo de abajo por el tuyo.

   ```sh
   curl -LO https://github.com/lunaboxhq/luna/releases/download/v0.2.3/luna-0.2.3-linux-amd64.tar.gz
   curl -LO https://github.com/lunaboxhq/luna/releases/download/v0.2.3/SHA256SUMS
   ```

2. Comprueba el archivo con las sumas de comprobación. El comando imprime `OK` para él. En macOS, usa `shasum -a 256` en lugar de `sha256sum`.

   ```sh
   sha256sum --check --ignore-missing SHA256SUMS
   ```

3. Descomprímelo y pon el directorio en tu `PATH`.

   ```sh
   tar -xzf luna-0.2.3-linux-amd64.tar.gz
   export PATH="$PWD/luna-0.2.3-linux-amd64:$PATH"
   ```

4. Comprueba la versión.

   ```sh
   luna --version
   ```

En Windows, en PowerShell, los mismos pasos son estos. Compara el hash que imprime `Get-FileHash` con la línea del archivo en `SHA256SUMS`:

```powershell
Invoke-WebRequest https://github.com/lunaboxhq/luna/releases/download/v0.2.3/luna-0.2.3-windows-amd64.zip -OutFile luna-0.2.3-windows-amd64.zip
Invoke-WebRequest https://github.com/lunaboxhq/luna/releases/download/v0.2.3/SHA256SUMS -OutFile SHA256SUMS
Get-FileHash luna-0.2.3-windows-amd64.zip -Algorithm SHA256
Expand-Archive luna-0.2.3-windows-amd64.zip -DestinationPath .
$env:Path = "$PWD\luna-0.2.3-windows-amd64;$env:Path"
luna --version
```

Luna encuentra sus archivos en un directorio `lib/luna/`, junto al ejecutable y en los tres directorios que están encima de él, así que mantén `lib/` junto a `luna` y no muevas el ejecutable solo. En Linux y macOS un enlace simbólico a `luna` funciona, porque luna encuentra el directorio del programa que realmente ejecuta:

```sh
mkdir -p ~/.local/bin
ln -s "$PWD/luna-0.2.3-linux-amd64/luna" ~/.local/bin/luna
```

Luna es un programa estático. No necesita nada más en tu equipo y no usa ningún compilador de tu sistema.

## Compila desde el código fuente

Necesitas un luna. Cualquier versión sirve (instálala con una de las formas de arriba). luna se compila con luna, y no hace falta nada más: ni otra herramienta de compilación ni un compilador de tu sistema. Compilar desde el código fuente funciona en Linux; para macOS y Windows, usa una versión publicada.

1. Clona el repositorio y entra en él.

   ```sh
   git clone https://github.com/lunaboxhq/luna
   cd luna
   ```

2. Compila luna.

   ```sh
   luna task all
   ```

   La primera compilación tarda mucho. `luna task prepare` descarga las fuentes fijadas y genera las tablas. `luna task gen0` descarga la semilla, que es la versión publicada Alba (0.1.0), y la comprueba con la suma fijada en `scripts/seed.lock`; después la semilla compila el backend de luna, que es LLVM, Clang y LLD, a partir de los paquetes de Alpine y del código fuente de LLVM. `luna build` compila luna con él, y `luna task tour` compila el sitio de documentación de luna. Las siguientes compilaciones reutilizan ese trabajo. Si no necesitas el sitio, ejecuta `luna task prepare gen0 compile`.

   Si no tienes ningún luna, `sh scripts/seed.sh` descarga y descomprime la semilla en `build/seed/`; usa `build/seed/luna` en lugar de `luna`.

3. Comprueba la versión.

   ```sh
   ./luna --version
   ```

   ```text
   luna 0.2.3 creciente (<commit>)
   ```

`luna build` escribe el ejecutable en `./luna`, en la raíz del repositorio. El ejecutable pesa unos 250 MiB, porque el compilador va dentro. Una compilación de un commit que no es una versión publicada dice `creciente` (creciente, en fase de luna creciente) en lugar del nombre de la versión.

Docker no hace falta. Es una forma más de crear la generación 0, desde cero y sin ningún luna anterior: `luna task gen0 -- --docker`. Así es como el proyecto comprueba que la semilla es honesta.

## Targets

`luna build` crea ejecutables estáticos para estos targets con el mismo `luna`, desde cualquiera de ellos:

- Linux: `linux/amd64`, `linux/arm64` y `linux/rv64`.
- Windows: `windows/amd64`.
- macOS: `macos/arm64` y `macos/amd64`.

```sh
luna build -t linux/arm64 -t windows/amd64
```

Los bundles con la biblioteca C, sus cabeceras y las bibliotecas de runtime de cada target vienen con la versión publicada y con una compilación desde el código fuente. No instalas nada para un target.

## Ejecuta las pruebas (opcional)

`luna task smoke -- all` ejecuta todas las pruebas. Las pruebas se ejecutan con un entorno vacío, así que demuestran que luna no necesita nada de tu sistema. La ejecución tarda un rato.

Siguiente: [Tu primer programa](hello.md).
