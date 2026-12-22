# Celular Virtual Android

Instalador para Windows que prepara um emulador Android com Google Play. O projeto descarrega as ferramentas necessárias durante a instalação.

**Créditos do projeto original** JCSUSHYJC

## Instalação rápida

1. No GitHub, abra **Code → Download ZIP** ou descarregue uma versão publicada em **Releases**.
2. Extraia todos os ficheiros para uma pasta.
3. Clique duas vezes em **INSTALAR.cmd**.
4. Aguarde os downloads e a criação do dispositivo. A primeira inicialização pode demorar vários minutos.
5. Nas próximas utilizações, abra **Abrir celular Android** na Área de Trabalho ou execute **ABRIR CELULAR.cmd**.

## Requisitos

- Windows 10 ou 11 x64, com virtualização disponível para melhor desempenho.
- Internet e pelo menos 12 GB livres no disco de destino. Os downloads têm vários GB.
- O instalador utiliza o PowerShell incluído no Windows. Procura Java 17 ou superior e descarrega o JRE 17 do Adoptium se necessário.

O instalador aceita automaticamente as licenças do SDK Android. Consulte os [termos do SDK](https://developer.android.com/studio/terms) antes de executar. Os componentes Android e Google Play são fornecidos pelos respetivos titulares.

## Ficheiros

```text
INSTALAR.cmd
ABRIR CELULAR.cmd
LEIA-ME.txt
_interno/
  instalar.ps1
  abrir.ps1
  pacotes.ps1
docs/
  PUBLICAR-NO-GITHUB.md
README.md
.gitignore
.gitattributes
```

Os dados e downloads ficam em `%USERPROFILE%\CelularVirtual`. O código do projeto pode ficar noutra pasta.

## Se ocorrer um erro

Leia a mensagem apresentada pelo instalador. Os logs de instalação ficam em `%TEMP%` com nomes iniciados por `celular-`. Os logs de abertura ficam em `%USERPROFILE%\CelularVirtual\logs`.

Pode repetir a instalação. Os pacotes completos são reutilizados e o download da imagem pode ser retomado quando o servidor o permite. Se a virtualização estiver indisponível, a inicialização pode ser lenta ou falhar.

Para remover o dispositivo, feche o emulador e guarde primeiro os dados de que precisa. Depois apague `%USERPROFILE%\CelularVirtual` e o atalho da Área de Trabalho. A pasta contém os dados do Android instalado.

## Publicar no GitHub

Consulte o [guia de publicação](docs/PUBLICAR-NO-GITHUB.md).
