---
title: Preguntas
order: 10
---

# Preguntas

## ¿Qué es luna?

Luna es un runtime y un toolchain de Lua 5.1 en un solo ejecutable estático. `luna run` ejecuta un script de Lua. `luna build` convierte un programa en un binario estático que se ejecuta por sí solo, sin tener nada más instalado.

## ¿Necesito instalar Lua primero?

No. El ejecutable `luna` contiene Lua 5.1.5, sus bibliotecas estándar y los módulos de @std. `luna build` incluye el mismo runtime en cada binario que genera.

## ¿Necesito un compilador de C?

No. Luna contiene Clang, LLVM y LLD. Nunca ejecuta una herramienta de tu sistema. `luna cc` y `luna c++` son compiladores completos integrados en `luna`.

## ¿Puedo descargar una versión publicada?

Sí. Cada versión publicada en la [página de versiones](https://github.com/lunaboxhq/luna/releases) tiene un archivo por sistema, y los instaladores `https://lunabox.org/install.sh` y `https://lunabox.org/install.ps1` descargan uno; [Instala luna](../start/install.md) explica cómo usarlos. También puedes compilar luna desde el código fuente con `luna task all`, como describe el README del repositorio.

## ¿En qué sistemas corre luna, y para cuáles puede compilar?

Luna corre en Linux (amd64, arm64 y riscv64), macOS (Apple silicon e Intel) y Windows (amd64, Windows 10 versión 1903 o posterior). Desde cualquiera de ellos, `luna build` genera ejecutables estáticos para `linux/amd64`, `linux/arm64`, `linux/rv64` (con la biblioteca C musl), `windows/amd64`, `macos/arm64` y `macos/amd64`. WebAssembly todavía no está disponible. Consulta [Targets y modos de optimización](../reference/targets.md).

## ¿Qué tamaño tiene un binario?

Un programa que llama a `print` ocupa 282,008 bytes con el valor por defecto `-O speed`, unos 275 KiB. Esta versión de luna lo midió en `linux/amd64`. Con `-O size` ocupa unos 239 KiB. Consulta [Haz un binario más pequeño](../guides/size.md).

## ¿Es luna estable?

Todavía no. Luna está en beta: la versión actual es Lucero (0.2.3), la primera beta. Las funciones que el README marca como hechas funcionan y tienen pruebas, pero los comandos, las opciones, la salida y `@std` todavía pueden cambiar antes de la 1.0.

## ¿Luna ejecuta mi código de Lua 5.1?

Sí. Luna ejecuta Lua 5.1.5, así que el código escrito para Lua 5.1 se ejecuta en `luna run` y en los binarios. Lua 5.1 no tiene operadores de bits ni enteros de 64 bits. [`@std.bit`] y [`@std.int64`] los proporcionan.

## ¿Luna tiene un gestor de paquetes?

Luna gestiona las bibliotecas de tu proyecto, y no tiene un registro propio. `luna add github.com/owner/repo` añade un repositorio git como dependencia: escribe `[dependencies]` en `Luna.toml`, fija los archivos exactos en `Luna.lock` y los descarga. `luna tidy` deja los dos archivos fieles al código. Consulta [Usar bibliotecas de otros](../guides/dependencies.md). Los módulos propios de un proyecto son archivos de Lua del proyecto, y la biblioteca estándar, @std, viene incluida.

## ¿Dónde guarda luna su caché?

Luna usa `LUNA_CACHE_DIR` cuando está definida. Si no, usa el directorio `cache` dentro de su propia instalación (junto a `lib/luna/`) cuando puede escribir allí. Si no puede, como en una instalación de solo lectura, usa `$XDG_CACHE_HOME/luna`, y después `$HOME/.cache/luna`. Consulta [Variables de entorno](../reference/environment.md).

## ¿Dónde encuentro el significado de un mensaje?

Ejecuta `luna --explain` con el código del mensaje, como `luna --explain E0299`. Consulta [Códigos de error y de lint](../reference/codes.md).
