# Publicar no GitHub

## Pelo navegador

1. Entre no [GitHub](https://github.com/) e abra [New repository](https://github.com/new).
2. Escolha o nome `celular-virtual-android` e a visibilidade pública ou privada.
3. Para um repositório novo, deixe as opções de criar README, .gitignore e licença desmarcadas. O projeto já inclui os dois primeiros ficheiros.
4. Clique em **Create repository**.
5. Na página do repositório, escolha **uploading an existing file** ou **Add file → Upload files**.
6. Arraste os conteúdos da pasta do projeto para a página. Inclua `_interno`, `docs`, `.gitignore` e `.gitattributes`. Confirme que `INSTALAR.cmd` aparece na raiz.
7. Escreva uma mensagem como `Instalação inicial do projeto` e confirme o commit.
8. Abra a página do repositório e confira se os ficheiros estão nos locais indicados no README.

O navegador aceita até 25 MiB por ficheiro. Os componentes Android são descarregados na instalação e ficam fora do repositório.

## Com Git no Windows

Instale o [Git para Windows](https://git-scm.com/download/win) se ainda não estiver disponível. Abra o PowerShell na pasta do projeto. Substitua `SEU-USUARIO` pelo seu nome no GitHub.

Para um repositório novo e vazio no GitHub, execute

```powershell
git init -b main
git add .
git status
git commit -m "Instalação inicial do projeto"
git remote add origin https://github.com/SEU-USUARIO/celular-virtual-android.git
git push -u origin main
```

Se o Git pedir a identidade do autor, configure o nome e o endereço que pretende associar aos commits e repita o commit

```powershell
git config --global user.name "Alves de Carvalho"
git config --global user.email "SEU-EMAIL"
```

Conclua a autenticação solicitada pelo GitHub. Se o repositório remoto já tiver commits, clone-o primeiro e copie os ficheiros para a cópia clonada antes de fazer commit e push.

## Atualizações e versões

Depois de editar os ficheiros, use

```powershell
git add .
git status
git commit -m "Atualiza o instalador"
git push
```

Para disponibilizar uma versão identificada, abra **Releases → Draft a new release**, crie uma etiqueta como `v1.0.0` e publique a versão. O GitHub disponibiliza arquivos ZIP do código. Quem descarregar deve extrair o ZIP antes de executar `INSTALAR.cmd`.

## Referências

- [Criar um repositório](https://docs.github.com/en/repositories/creating-and-managing-repositories/creating-a-new-repository)
- [Carregar ficheiros](https://docs.github.com/en/repositories/working-with-files/managing-files/adding-a-file-to-a-repository)
- [Publicar código local com Git](https://docs.github.com/en/migrations/importing-source-code/using-the-command-line-to-import-source-code/adding-locally-hosted-code-to-github)
