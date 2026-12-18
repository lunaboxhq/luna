---
title: Instale o luna
order: 10
---

# Instale o luna

Ao terminar, você terá um executável `luna`, e `luna --version` imprime a versão dele. A versão publicada atual é a **Lucero** (0.2.3), a primeira beta. O luna roda em Linux (amd64, arm64 e riscv64), macOS (Apple silicon e Intel) e Windows (amd64, Windows 10 versão 1903 ou posterior), e compila programas para mais sistemas, como diz [Targets](#targets).

Há três formas: o instalador, um arquivo de versão que você baixa por conta própria, ou uma compilação a partir do código-fonte.

## Use o instalador

O instalador baixa a versão, confere-a com o `SHA256SUMS` da versão, descompacta-a em um único diretório e não altera mais nada na sua máquina. Ele nunca edita os arquivos do shell: imprime a linha para o seu `PATH` (no Windows, ele pergunta antes).

No Linux e no macOS:

```sh
curl -fsSL https://lunabox.org/install.sh | sh
```

No Windows, no PowerShell:

```powershell
irm https://lunabox.org/install.ps1 | iex
```

O luna vai para `$HOME/.luna` (`%USERPROFILE%\.luna` no Windows). Dentro desse prefixo, `versions/<version>/` guarda `luna` e o seu `lib/`, e `bin/luna` é um link para ele (no Windows, `current` é uma junção para a versão, e `current` é o que vai para o seu `PATH`). Lá o luna também guarda o seu cache, em `versions/<version>/cache`, então remover uma versão remove o cache dela (`LUNA_CACHE_DIR` o põe em outro lugar; uma instalação somente leitura usa `~/.cache/luna`). Adicione ao seu `PATH` o diretório que o instalador indicar, abra um novo terminal e confira a versão:

```sh
luna --version
```

```text
luna 0.2.3 Lucero (<commit>)
```

Os dois instaladores aceitam as mesmas duas opções. Cada um também lê uma variável de ambiente, que a opção substitui.

| Opção | Variável | Significado |
|---|---|---|
| `--prefix DIR` (Windows: `-Prefix DIR`) | `LUNA_HOME` | Onde o luna vai ficar. O padrão é `$HOME/.luna`. |
| `--version V` (Windows: `-Version V`) | `LUNA_VERSION` | A versão a instalar, como `0.2.3`. O padrão é a mais recente. |

As opções chegam ao script depois de `sh -s --`:

```sh
curl -fsSL https://lunabox.org/install.sh | sh -s -- --prefix ~/tools/luna --version 0.2.3
```

No Windows, passe as opções ao script como um bloco de script. `-AddToPath` adiciona o luna ao seu `PATH` de usuário sem perguntar, e `-NoPath` nunca o altera:

```powershell
& ([scriptblock]::Create((irm https://lunabox.org/install.ps1))) -Prefix D:\luna -Version 0.2.3 -NoPath
```

O instalador do Unix precisa de `curl` ou `wget`, `tar`, `gzip` e `sha256sum` ou `shasum`, e verifica isso antes de baixar qualquer coisa. Ele escolhe o arquivo do seu sistema e da sua arquitetura. Rode-o de novo para atualizar: ele instala a nova versão, aponta `bin/luna` para ela e remove a antiga.

## Baixe o arquivo

Cada versão tem dois arquivos por sistema, e um `SHA256SUMS` com as somas deles. Os arquivos da 0.2.3 são:

| Sistema | Arquivo |
|---|---|
| Linux | `luna-0.2.3-linux-amd64.tar.gz`, `luna-0.2.3-linux-arm64.tar.gz`, `luna-0.2.3-linux-rv64.tar.gz` |
| macOS | `luna-0.2.3-macos-arm64.tar.gz`, `luna-0.2.3-macos-amd64.tar.gz` |
| Windows | `luna-0.2.3-windows-amd64.zip` |

Eles estão na [página de versões](https://github.com/lunaboxhq/luna/releases/tag/v0.2.3). Cada um contém um diretório com `luna` (`luna.exe` no Windows), o seu `lib/` (os bundles de target do compilador, `@std`, o servidor de linguagem e a documentação do luna, que `luna --tour` serve) e a `LICENSE`.

O arquivo acima é o que você baixa. O mesmo nome com `-selfhost` antes da extensão (`luna-0.2.3-linux-amd64-selfhost.tar.gz`) traz os mesmos arquivos mais `lib/luna/host/`, o backend com que o luna é ligado. Nada do que você roda lê esse diretório, e ele tem mais da metade do tamanho; por isso você só precisa desse arquivo para [compilar o luna](#compile-a-partir-do-código-fonte) sem rede, a partir de uma versão publicada. Os instaladores usam o primeiro arquivo.

1. Baixe o arquivo da sua máquina e o arquivo com as somas. Troque o nome do arquivo abaixo pelo seu.

   ```sh
   curl -LO https://github.com/lunaboxhq/luna/releases/download/v0.2.3/luna-0.2.3-linux-amd64.tar.gz
   curl -LO https://github.com/lunaboxhq/luna/releases/download/v0.2.3/SHA256SUMS
   ```

2. Confira o arquivo com as somas. O comando imprime `OK` para ele. No macOS, use `shasum -a 256` no lugar de `sha256sum`.

   ```sh
   sha256sum --check --ignore-missing SHA256SUMS
   ```

3. Descompacte-o e coloque o diretório no seu `PATH`.

   ```sh
   tar -xzf luna-0.2.3-linux-amd64.tar.gz
   export PATH="$PWD/luna-0.2.3-linux-amd64:$PATH"
   ```

4. Confira a versão.

   ```sh
   luna --version
   ```

No Windows, no PowerShell, os mesmos passos são estes. Compare o hash que `Get-FileHash` imprime com a linha do arquivo em `SHA256SUMS`:

```powershell
Invoke-WebRequest https://github.com/lunaboxhq/luna/releases/download/v0.2.3/luna-0.2.3-windows-amd64.zip -OutFile luna-0.2.3-windows-amd64.zip
Invoke-WebRequest https://github.com/lunaboxhq/luna/releases/download/v0.2.3/SHA256SUMS -OutFile SHA256SUMS
Get-FileHash luna-0.2.3-windows-amd64.zip -Algorithm SHA256
Expand-Archive luna-0.2.3-windows-amd64.zip -DestinationPath .
$env:Path = "$PWD\luna-0.2.3-windows-amd64;$env:Path"
luna --version
```

O luna encontra os seus arquivos em um diretório `lib/luna/`, ao lado do executável e nos três diretórios acima dele; por isso mantenha `lib/` ao lado de `luna` e não mova o executável sozinho. No Linux e no macOS, um link simbólico para `luna` funciona, porque o luna encontra o diretório do programa que de fato executa:

```sh
mkdir -p ~/.local/bin
ln -s "$PWD/luna-0.2.3-linux-amd64/luna" ~/.local/bin/luna
```

O luna é um programa estático. Ele não precisa de nada mais na sua máquina e não usa um compilador do seu sistema.

## Compile a partir do código-fonte

Você precisa de um programa: um luna. Qualquer versão publicada serve (instale-a com uma das formas acima). O luna é compilado pelo luna, e nada mais é necessário: nenhuma outra ferramenta de compilação e nenhum compilador do seu sistema. Compilar a partir do código-fonte funciona no Linux; para macOS e Windows, use uma versão publicada.

1. Clone o repositório e entre nele.

   ```sh
   git clone https://github.com/lunaboxhq/luna
   cd luna
   ```

2. Compile o luna.

   ```sh
   luna task all
   ```

   A primeira compilação demora bastante. `luna task prepare` baixa as fontes fixadas e gera as tabelas. `luna task gen0` baixa a semente, que é a versão Alba (0.1.0), e confere com a soma fixada em `scripts/seed.lock`; depois a semente compila o backend do luna, que é LLVM, Clang e LLD, a partir dos pacotes do Alpine e do código-fonte do LLVM. `luna build` compila o luna com ele, e `luna task tour` compila o site de documentação do luna. As compilações seguintes reaproveitam esse trabalho. Se você não precisa do site, rode `luna task prepare gen0 compile`.

   Se você não tem nenhum luna, `sh scripts/seed.sh` baixa e descompacta a semente em `build/seed/`; use `build/seed/luna` no lugar de `luna`.

3. Confira a versão.

   ```sh
   ./luna --version
   ```

   ```text
   luna 0.2.3 creciente (<commit>)
   ```

O `luna build` escreve o executável em `./luna`, na raiz do repositório. O executável tem cerca de 250 MiB, porque o compilador está dentro dele. Uma compilação de um commit que não é uma versão publicada diz `creciente` (crescente) no lugar do nome da versão.

O Docker não é necessário. Ele é mais uma forma de fazer a geração 0, do zero e sem nenhum luna anterior: `luna task gen0 -- --docker`. É assim que o projeto verifica que a semente é honesta.

## Targets

`luna build` cria executáveis estáticos para estes targets com o mesmo `luna`, a partir de qualquer um deles:

- Linux: `linux/amd64`, `linux/arm64` e `linux/rv64`.
- Windows: `windows/amd64`.
- macOS: `macos/arm64` e `macos/amd64`.

```sh
luna build -t linux/arm64 -t windows/amd64
```

Os bundles com a biblioteca C, os seus cabeçalhos e as bibliotecas de runtime de cada target vêm com a versão publicada e com uma compilação a partir do código-fonte. Você não instala nada para um target.

## Rode os testes (opcional)

`luna task smoke -- all` executa todos os testes. Os testes rodam com um ambiente vazio, então mostram que o luna não precisa de nada do seu sistema. A execução demora um pouco.

Próximo: [Seu primeiro programa](hello.md).
