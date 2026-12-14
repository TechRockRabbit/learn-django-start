# Guia de estudo: Django + Docker + Git

Resumo de tudo o que foi montado no projeto `learn-django-start`: os conceitos, os comandos, a ordem dos passos e os erros que já apareceram no caminho (com a solução de cada um).

**Como usar este guia:**

- Esqueceu **como ligar o ambiente**? Vá direto à seção 4 (rotina diária).
- Vai **montar o ambiente numa máquina nova**? Seção 5.
- Deu **erro**? Seção 9.
- Quer **relembrar um conceito**? Seção 2.

---

## 1. Visão geral

### O objetivo

Ter **o mesmo ambiente de desenvolvimento** no PC do trabalho e no PC de casa, sem instalar Python, Django nem Postgres em nenhum dos dois. Tudo roda em containers. As máquinas só precisam de:

- **WSL2 + Ubuntu**: um Linux de verdade dentro do Windows;
- **Docker Desktop**: roda os containers;
- **Git**: leva o código de uma máquina para a outra, via GitHub;
- **VS Code**: o editor, com as extensões **WSL** e **Dev Containers**.

### Como as peças se encaixam

```
 PC (Windows)
 └── WSL2 (Ubuntu)  ← o código fica AQUI: ~/projetos/learn-django-start
      ├── git ─────────────► GitHub (a ponte entre trabalho e casa)
      └── docker compose
           ├── web  (Python 3.13 + Django)  → http://localhost:8000
           └── db   (Postgres 17)           → só acessível pelo web
```

### O que viaja pelo Git e o que não viaja

| Viaja (vai pro GitHub) | Não viaja (fica em cada máquina) |
|---|---|
| código (`config/`, `manage.py`, apps) | `.env` (segredos e configuração local) |
| `Dockerfile`, `compose.yaml` | dados do banco (volume `pgdata`) |
| `requirements.txt` | chave SSH (uma por máquina) |
| `.env.example` (o modelo do `.env`) | imagens e containers do Docker |
| `.devcontainer/devcontainer.json` | |

**Consequência importante:** cada máquina tem **o seu próprio banco**. Um superusuário criado no trabalho **não existe** em casa.

---

## 2. Conceitos essenciais (glossário)

### Linux / WSL

| Termo | O que é |
|---|---|
| **WSL** | o Linux (Ubuntu) rodando dentro do Windows. Todo o projeto vive nele |
| **`~`** | atalho para a sua pasta pessoal no Linux (`/home/seu-usuario`) |
| **`~/projetos` × `/mnt/c/...`** | guarde projetos **sempre** em `~/projetos`. Em `/mnt/c` (o disco do Windows), o Docker fica muito lento e o recarregamento automático falha |
| **prompt** | o texto antes do cursor, como `usuario@pc:~/projetos/learn-django-start$`. Mostra **quem** você é e **onde** está |
| **`$( ... )`** | substituição de comando: o bash executa o que está dentro e troca pelo resultado. `$(id -u)` vira `1000`. Sem o `$`, vira texto comum |
| **UID / GID** | o número do seu usuário e do seu grupo no Linux (geralmente `1000`). Descubra com `id -u` e `id -g` |
| **root** | o administrador do Linux, com poder total |

### Git e GitHub

| Termo | O que é |
|---|---|
| **repositório** | a pasta do projeto com histórico. O histórico mora na pasta oculta `.git` |
| **commit** | uma "foto" do projeto, com uma mensagem descrevendo a mudança |
| **branch** | uma linha de desenvolvimento. A deste projeto se chama **`master`** (o padrão atual do mercado é `main`; os dois funcionam igual) |
| **remote / `origin`** | o endereço do repositório no GitHub. `origin` é só o apelido padrão |
| **`-u` no primeiro push** | liga a branch local à do GitHub. Depois disso, basta `git push` e `git pull` |
| **`.gitignore`** | lista do que o Git deve ignorar (segredos, arquivos gerados, banco local) |
| **URL HTTPS × SSH** | `https://github.com/...` pede usuário e token (a senha da conta **não** funciona). `git@github.com:...` usa a chave SSH. **Use sempre a SSH** |
| **Conventional Commits** | padrão de mensagem: `feat:` (funcionalidade nova), `fix:` (correção), `docs:` (documentação), `chore:` (manutenção), `build:` (build e dependências) |

### SSH

| Termo | O que é |
|---|---|
| **par de chaves** | dois arquivos: a chave **privada** (`~/.ssh/id_ed25519`), que **nunca** sai da máquina, e a **pública** (`~/.ssh/id_ed25519.pub`), que vai pro GitHub |
| **analogia** | a pública é um cadeado que você entrega ao GitHub. A privada é a única chave que abre ele |
| **uma chave por máquina** | `pc-trabalho` e `pc-casa`. Se uma vazar, você revoga só ela. **Nunca copie a chave de uma máquina para outra** |
| **passphrase** | senha que protege a chave privada caso alguém copie o arquivo |
| **keychain** | programa que guarda a chave desbloqueada: você digita a passphrase uma vez por sessão |
| **fingerprint** | a "impressão digital" do servidor. Na primeira conexão, confira antes de responder `yes`. A do GitHub (ED25519) é `SHA256:+DiY3wvvV6TuJJhbpZisF/zLDA0zPMSvHdkr4UvCOqU` |

### Docker

| Termo | O que é |
|---|---|
| **imagem** | a receita congelada: sistema + programas instalados. Não muda |
| **container** | a imagem rodando. É **descartável**: o que fica só dentro dele some quando ele é removido |
| **analogia** | imagem = classe, container = objeto |
| **Dockerfile** | o arquivo com a receita da sua imagem |
| **camadas e cache** | cada instrução do Dockerfile vira uma camada. Se nada mudou, o Docker reaproveita (`CACHED`). Por isso o `requirements.txt` é copiado **antes** do código: as dependências só são reinstaladas quando ele muda |
| **Docker Hub** | o "GitHub de imagens", de onde vêm `python:3.13-slim` e `postgres:17` |

### Instruções do Dockerfile

| Instrução | Quando roda | O que faz |
|---|---|---|
| `FROM` | build | escolhe a imagem base. Com `AS nome`, dá nome ao estágio |
| `ARG` | build | parâmetro do build, com valor padrão (ex.: `ARG UID=1000`) |
| `WORKDIR` | build | cria a pasta e entra nela (como `mkdir` + `cd`) |
| `COPY` | build | **copia** arquivos do seu PC para dentro da imagem. É uma foto: mudanças depois não aparecem até um novo build |
| `RUN` | build | executa um comando **ao construir** a imagem (ex.: instalar pacotes) |
| `USER` | build | troca o usuário daqui em diante |
| `CMD` | **ao iniciar o container** | o comando padrão do container. Pode ser sobrescrito no `docker run`/`compose run` |

**`RUN` × `CMD`:** o `RUN` acontece **uma vez**, no build. O `CMD` acontece **toda vez** que um container liga.

### Volumes

| | Bind mount (`.:/app`) | Volume nomeado (`pgdata`) |
|---|---|---|
| **Analogia** | uma pasta compartilhada | um cofre que o Docker guarda pra você |
| **Onde fica** | na **sua** pasta do projeto | numa área gerenciada pelo Docker |
| **Quem mexe** | você (VS Code) e o container | só o Postgres |
| **Usado para** | o código | os dados do banco |
| **Sobrevive ao `down`?** | sim | sim |
| **Apagado pelo `down -v`?** | não | **sim** |

**`COPY` × volume:** o `COPY` tira uma foto na hora do build. O volume liga as pastas **ao vivo**. Em desenvolvimento, o código vem pelo volume (por isso o Django recarrega quando você salva). Em produção, não existe volume de código: a imagem leva tudo via `COPY`.

### Portas e rede

| Termo | O que é |
|---|---|
| **`ports: "8000:8000"`** | `porta da SUA máquina : porta do CONTAINER`. Sem isso, o servidor roda, mas o navegador não chega até ele |
| **`0.0.0.0:8000`** | faz o Django aceitar conexões vindas de fora do container. Com `127.0.0.1`, só o próprio container acessaria |
| **rede interna do Compose** | cada serviço é encontrado pelo **nome**. O Django acha o banco em `db:5432` |
| **`localhost` dentro de um container** | significa "o próprio container". Por isso o host do banco é `db`, e não `localhost` |
| **porta sem seta no `docker compose ps`** | (ex.: `5432/tcp`) só existe dentro da rede do Compose. É o caso do banco: menos coisa exposta |

### Compose

| Termo | O que é |
|---|---|
| **`compose.yaml`** | o arquivo que descreve os containers do projeto. Substitui os comandos `docker run` gigantes |
| **serviço** | cada container do projeto (`web` e `db`) |
| **`env_file: .env`** | entrega as variáveis do `.env` **para dentro** do container |
| **`${UID}`** | o Compose lê o valor do `.env` e substitui no próprio `compose.yaml` |
| **`$$POSTGRES_USER`** | o `$$` diz ao Compose "não substitua, deixe para o container resolver" |
| **`healthcheck`** | o Docker pergunta periodicamente ao Postgres se ele está pronto (`pg_isready`) |
| **`depends_on` + `service_healthy`** | o `web` só sobe depois que o `db` estiver pronto |
| **YAML** | a indentação define a estrutura. Use **espaços, nunca Tab** (2 por nível) |

### Variáveis de ambiente e `.env`

| Termo | O que é |
|---|---|
| **variável de ambiente** | configuração que o programa lê do ambiente, e não do código. Padrão de mercado (*12-Factor App*): segredos e configuração **fora do código** |
| **`.env`** | os valores **reais** desta máquina. **Nunca vai pro Git** |
| **`.env.example`** | o modelo, com os nomes das variáveis. **Vai pro Git** e documenta o que precisa ser preenchido |
| **`os.environ["X"]`** | lê a variável e **dá erro** se ela faltar. Usado no que é obrigatório (`SECRET_KEY`, banco) |
| **`os.environ.get("X", "0")`** | lê a variável e usa um valor padrão se ela faltar |
| **tudo é texto** | variáveis de ambiente são sempre texto. Por isso `DEBUG = ... == "1"` converte para verdadeiro/falso |

### Segurança e boas práticas

| Termo | O que é |
|---|---|
| **usuário não-root** | a aplicação roda como o usuário `app`, não como `root`. Se alguém explorar uma falha, o estrago fica limitado. É o **princípio do menor privilégio** |
| **multi-stage build** | um Dockerfile com mais de um estágio. `base` = o essencial (vai pra produção). `dev` = `base` + ferramentas de desenvolvimento (git, ssh) |
| **Dev Container** | o VS Code rodando **dentro** do container. O editor enxerga o Django instalado na imagem (autocomplete, sem falsos erros) |

---

## 3. O projeto como está hoje

```
learn-django-start/
├── .devcontainer/
│   └── devcontainer.json   ← configura o VS Code dentro do container
├── config/                 ← configurações do Django (settings.py, urls.py...)
├── .env                    ← valores reais desta máquina (NÃO vai pro Git)
├── .env.example            ← modelo do .env (vai pro Git)
├── .gitignore              ← o que o Git ignora
├── Dockerfile              ← receita da imagem (estágios base e dev)
├── compose.yaml            ← os serviços web e db
├── manage.py               ← o "controle remoto" do Django
└── requirements.txt        ← bibliotecas Python
```

### `Dockerfile`

```dockerfile
FROM python:3.13-slim AS base

ARG UID=1000
ARG GID=1000

RUN groupadd -g ${GID} app && useradd -m -u ${UID} -g ${GID} app

WORKDIR /app
COPY requirements.txt .

RUN pip install -r requirements.txt

USER app

CMD ["python", "manage.py", "runserver", "0.0.0.0:8000"]

FROM base AS dev

USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends git openssh-client \
 && rm -rf /var/lib/apt/lists/*
USER app
```

Pontos que é fácil esquecer:

- O `pip install` roda **antes** do `USER app`, porque instalar no Python do sistema exige root.
- No estágio `dev`, a troca para `root` é **temporária**: o `USER app` do final é obrigatório. Sem ele, o container volta a rodar como root.
- Os `\` no fim das linhas continuam o mesmo comando na linha seguinte.

### `compose.yaml`

```yaml
services:
  web:
    build:
      context: .
      target: dev
      args:
        UID: ${UID}
        GID: ${GID}
    ports:
      - "8000:8000"
    volumes:
      - .:/app
    env_file: .env
    depends_on:
      db:
        condition: service_healthy

  db:
    image: postgres:17
    env_file: .env
    volumes:
      - pgdata:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U $$POSTGRES_USER -d $$POSTGRES_DB"]
      interval: 5s
      timeout: 3s
      retries: 10

volumes:
  pgdata:
```

- `target: dev` precisa bater **exatamente** com o nome do estágio no Dockerfile (`FROM base AS dev`).
- A versão do Postgres está fixada (`17`) para não mudar sozinha.

### `requirements.txt`

```
Django>=5.2,<5.3
psycopg[binary]>=3.2,<4
```

- `Django>=5.2,<5.3`: qualquer versão 5.2.x (a versão com suporte longo).
- `psycopg[binary]`: o "tradutor" entre o Django e o Postgres, já compilado.

### `.env` (modelo com valores de desenvolvimento)

Os nomes abaixo são **exatamente** os que o `config/settings.py` deste projeto lê:

```
#DJANGO
DJANGO_SECRETKEY=gere-uma-chave-aleatoria
DJANGO_DEBUG=1
DJANGO_ALLOWED_HOST=localhost,127.0.0.1

#POSTGRES
POSTGRES_DB=app
POSTGRES_USER=app
POSTGRES_PASSWORD=app
POSTGRES_HOST=db
POSTGRES_PORT=5432

#SEU USUÁRIO
UID=1000
GID=1000
```

| Variável | Pra que serve |
|---|---|
| `DJANGO_SECRETKEY` | assinatura de segurança do Django. Sem ela, o Django não sobe. Gere uma por máquina |
| `DJANGO_DEBUG` | `1` liga o modo de desenvolvimento (páginas de erro detalhadas) |
| `DJANGO_ALLOWED_HOST` | endereços pelos quais o navegador pode acessar o Django |
| `POSTGRES_DB`, `POSTGRES_USER`, `POSTGRES_PASSWORD` | a imagem do Postgres usa esses nomes para criar o banco **na primeira subida** |
| `POSTGRES_HOST` | onde o Django procura o banco: o **nome do serviço** (`db`) |
| `POSTGRES_PORT` | a porta padrão do Postgres |
| `UID`, `GID` | os números do `id -u` e `id -g` desta máquina |

Formato: `NOME=valor`, **sem espaços** em volta do `=` e **sem aspas**.

### Trecho do `config/settings.py`

```python
import os

SECRET_KEY = os.environ["DJANGO_SECRETKEY"]
DEBUG = os.environ.get("DJANGO_DEBUG", "0") == "1"
ALLOWED_HOSTS = os.environ.get("DJANGO_ALLOWED_HOST", "").split(",")

DATABASES = {
    "default": {
        "ENGINE": "django.db.backends.postgresql",
        "NAME": os.environ["POSTGRES_DB"],
        "USER": os.environ["POSTGRES_USER"],
        "PASSWORD": os.environ["POSTGRES_PASSWORD"],
        "HOST": os.environ["POSTGRES_HOST"],
        "PORT": os.environ["POSTGRES_PORT"],
    }
}
```

### `.devcontainer/devcontainer.json`

```json
{
  "name": "learn-django",
  "dockerComposeFile": "../compose.yaml",
  "service": "web",
  "workspaceFolder": "/app",
  "shutdownAction": "none",
  "customizations": {
    "vscode": {
      "extensions": [
        "ms-python.python",
        "ms-python.vscode-pylance"
      ]
    }
  }
}
```

- `service: "web"`: o VS Code entra no container do Django, não no do banco.
- `shutdownAction: "none"`: fechar o VS Code **não** desliga os containers. Você controla com `up`/`down`.

---

## 4. Rotina diária

### Antes de tudo: onde estou?

| O `whoami` responde | Você está | Como saber também |
|---|---|---|
| seu usuário do Ubuntu (ex.: `arc_linux`) | no **WSL** | VS Code mostra **"WSL: Ubuntu"** no canto inferior esquerdo |
| `app` | **dentro do container** | VS Code mostra **"Dev Container: learn-django"** |

| Comando | Onde roda |
|---|---|
| tudo que começa com `docker` | **WSL** (dentro do container não existe Docker) |
| `git` | **WSL** (ou no container, se o `ssh -T git@github.com` funcionar lá) |
| `python manage.py ...` **sem prefixo** | **container** |
| `docker compose exec web python manage.py ...` | **WSL** (o prefixo entra no container) |

### Ao chegar na máquina

1. Abra o **Docker Desktop** e espere a baleia parar de se mexer. Para conferir: `docker ps` mostra uma tabela (mesmo vazia).
2. No terminal do **WSL**:
   ```bash
   cd ~/projetos/learn-django-start
   git pull
   docker compose up -d
   docker compose ps
   ```
   → `db` **healthy** e `web` **running**.
3. Se o `git pull` trouxe mudança no `requirements.txt` ou no `Dockerfile`: `docker compose up -d --build`.
4. Se trouxe migrations novas: `docker compose exec web python manage.py migrate`.
5. Abra o VS Code (`code .`) → `F1` → **Dev Containers: Reopen in Container**.
6. No terminal do VS Code, confira com `whoami` → `app`.

### Ao sair da máquina

No terminal do **WSL**:

```bash
git status          # confira: o .env NÃO pode aparecer
git add .
git commit -m "feat: descrição do que foi feito"
git push
docker compose down
```

**Esqueceu o push?** Na outra máquina o código não vai estar lá. Faça disso um reflexo.

**Nunca use `docker compose down -v` no dia a dia:** ele apaga o banco.

---

## 5. Montar o ambiente numa máquina nova

### Parte A: programas no Windows

| Programa | Como conferir | Se não tiver |
|---|---|---|
| WSL2 + Ubuntu | PowerShell: `wsl -l -v` → `Ubuntu` com `VERSION 2` | PowerShell como **administrador**: `wsl --install`, depois reinicie |
| Docker Desktop | abra o programa | baixe em docker.com |
| VS Code | abra o programa | baixe em code.visualstudio.com |

1. Docker Desktop → **Settings → Resources → WSL Integration** → ative o **Ubuntu** → **Apply & Restart**.
2. VS Code: instale as extensões **WSL** e **Dev Containers** (Microsoft).
3. No terminal do Ubuntu: `docker --version` e `docker compose version` mostram uma versão.

### Parte B: Git e SSH

```bash
git config --global user.name "Seu Nome"
git config --global user.email "seu-email@exemplo.com"
git config --global init.defaultBranch master

ssh-keygen -t ed25519 -C "nome-desta-maquina"    # Enter no local, defina passphrase
cat ~/.ssh/id_ed25519.pub                        # copie a linha inteira
```

- Cadastre a chave **pública** no GitHub: **foto do perfil → Settings → SSH and GPG keys → New SSH key**, tipo **Authentication Key**.
- Keychain (opcional):
  ```bash
  sudo apt install keychain
  echo 'eval "$(keychain --eval --quiet id_ed25519)"' >> ~/.bashrc
  ```
  Feche e reabra o terminal.
- Teste: `ssh -T git@github.com` → confira o fingerprint → `Hi TechRockRabbit!`. **Não siga sem esse "Hi".**

### Parte C: clonar e criar o `.env`

```bash
mkdir -p ~/projetos && cd ~/projetos
git clone git@github.com:TechRockRabbit/learn-django-start.git
cd learn-django-start
cp .env.example .env
python3 -c "import secrets; print(secrets.token_urlsafe(50))"   # gera a chave
id -u
id -g
```

Abra o `.env` (`code .env`) e preencha **todas** as variáveis (tabela da seção 3). Depois, **confira antes de subir**:

```bash
grep -nE "xxx|troque" .env    # não deve imprimir nada
cat .env                      # confira com os olhos
```

> ⚠️ **Por que conferir antes:** na primeira subida, o Postgres cria o banco com os valores do `.env` e grava no volume. Se subir com valores errados, corrigir o `.env` depois **não basta**: é preciso `docker compose down -v` e subir de novo.

### Parte D: subir

```bash
docker compose up -d --build     # a primeira vez demora: baixa as imagens
docker compose ps                # db healthy, web running
docker compose exec web python manage.py migrate
docker compose exec web python manage.py createsuperuser
```

- Teste: http://localhost:8000 (foguete) e http://localhost:8000/admin.
- Prova de que está no Postgres: `docker compose exec db psql -U app -d app -c "\dt"`.

### Parte E: Dev Container

`code .` → `F1` → **Dev Containers: Reopen in Container** → terminal do VS Code:

```bash
whoami                           # app
python manage.py showmigrations  # lista com [X]
ssh -T git@github.com            # Hi = push/pull funcionam de dentro do container
```

---

## 6. Referência de comandos

### Linux / WSL

| Comando | O que faz |
|---|---|
| `cd ~/projetos/learn-django-start` | entra na pasta do projeto |
| `ls` / `ls -la` | lista arquivos (`-la` mostra ocultos, donos e permissões) |
| `pwd` | mostra em que pasta você está |
| `mkdir -p pasta` | cria a pasta (o `-p` não reclama se já existir) |
| `cat arquivo` | mostra o conteúdo do arquivo |
| `rm arquivo` | apaga o arquivo |
| `code .` | abre a pasta atual no VS Code |
| `whoami` | mostra o usuário atual (descobre se você está no WSL ou no container) |
| `id -u` / `id -g` | número do seu usuário / grupo |
| `echo "$(id -u)"` | mostra o que o bash vai realmente passar adiante. Ótimo para depurar |
| `grep -n texto arquivo` | procura um texto no arquivo e mostra o número da linha |
| `tail -1 ~/.bashrc` | mostra a última linha do arquivo |
| `python3 -c "import secrets; print(secrets.token_urlsafe(50))"` | gera uma chave aleatória (para a `SECRET_KEY`) |
| `sudo apt install pacote` | instala um programa no Ubuntu |

### Git

| Comando | O que faz |
|---|---|
| `git config --global user.name "Nome"` | define o autor dos commits |
| `git config --global user.email "email"` | define o e-mail dos commits |
| `git config --global init.defaultBranch master` | nome da branch dos repositórios novos |
| `git config --global --list` | mostra as configurações |
| `git init` | transforma a pasta em repositório |
| `git clone git@github.com:USUARIO/REPO.git` | baixa um repositório (use a URL **SSH**) |
| `git status` | mostra o que mudou e o que vai entrar no commit |
| `git add .` | prepara todas as mudanças para o commit |
| `git commit -m "mensagem"` | grava o commit |
| `git push` | envia os commits para o GitHub |
| `git push -u origin master` | primeiro push: envia e liga a branch local à do GitHub |
| `git pull` | traz os commits do GitHub |
| `git log --oneline` | histórico resumido |
| `git diff` | mostra o que mudou, linha a linha |
| `git remote -v` | mostra o endereço do `origin` |
| `git remote add origin URL` | liga o repositório local ao GitHub |
| `git remote set-url origin URL` | troca o endereço (ex.: de HTTPS para SSH) |
| `git branch` | mostra as branches (`*` = a atual) |
| `git branch -m antigo novo` | renomeia a branch |
| `git mv nome-antigo nome-novo` | renomeia um arquivo **registrando** a mudança no Git |
| `git rm arquivo` | apaga o arquivo e registra no Git |
| `git rm -r --cached pasta` | tira do Git, mas **mantém** no disco (para algo commitado por engano) |
| `git check-ignore -v .env` | confirma se o arquivo está sendo ignorado, e por qual regra |
| `git ls-files` | lista os arquivos que o Git está versionando |

### SSH

| Comando | O que faz |
|---|---|
| `ls -la ~/.ssh` | mostra se já existem chaves |
| `ssh-keygen -t ed25519 -C "rotulo"` | gera um par de chaves |
| `cat ~/.ssh/id_ed25519.pub` | mostra a chave **pública** (a que vai pro GitHub) |
| `ssh -T git@github.com` | testa a autenticação no GitHub |
| `ssh -vT git@github.com` | o mesmo, mostrando o passo a passo (depuração) |

### Docker

| Comando | O que faz |
|---|---|
| `docker --version` | confirma que o Docker está instalado |
| `docker ps` | containers rodando (também confirma que o Docker Desktop está no ar) |
| `docker ps -a` | todos os containers, inclusive os parados |
| `docker images` | imagens baixadas/construídas |
| `docker build -t nome .` | constrói uma imagem a partir do Dockerfile desta pasta |
| `docker run --rm imagem` | cria um container, roda o `CMD` e apaga o container no fim |
| `docker run --rm -it imagem bash` | abre um terminal dentro de um container novo |
| `docker inspect imagem --format '{{.Config.Cmd}}'` | mostra o `CMD` gravado na imagem |
| `docker volume ls` | lista os volumes (ex.: `learn-django-start_pgdata`) |
| `docker container prune` | apaga os containers parados |

Flags do `docker run` (hoje substituídas pelo `compose.yaml`):

| Flag | Significado | No `compose.yaml` |
|---|---|---|
| `--rm` | apaga o container quando ele termina | (não se aplica) |
| `-it` | liga o terminal ao container | `stdin_open` / `tty` |
| `-p 8000:8000` | porta da máquina : porta do container | `ports:` |
| `-v "$(pwd)":/app` | volume: pasta atual ligada ao `/app` | `volumes:` |
| `--user "$(id -u):$(id -g)"` | roda com o seu usuário | `USER` no Dockerfile |

### Docker Compose (sempre no WSL, dentro da pasta do projeto)

| Comando | O que faz |
|---|---|
| `docker compose up -d` | sobe tudo em segundo plano |
| `docker compose up` | sobe mostrando os logs. **Ctrl+C derruba o servidor** |
| `docker compose up -d --build` | sobe reconstruindo a imagem (após mudar `Dockerfile` ou `requirements.txt`) |
| `docker compose ps` | status dos serviços |
| `docker compose logs -f web` | acompanha os logs do Django (**Ctrl+C sai só dos logs**) |
| `docker compose logs web` | mostra os logs e sai (útil para ver por que o `web` não subiu) |
| `docker compose exec web COMANDO` | roda um comando **no container que já está no ar** |
| `docker compose exec web bash` | abre um terminal dentro do container |
| `docker compose run --rm web COMANDO` | cria um container **temporário** (quando nada está no ar) |
| `docker compose down` | para e remove os containers. **Código e banco são preservados** |
| `docker compose down -v` | ⚠️ remove também os volumes: **apaga o banco** |
| `docker compose config` | mostra o `compose.yaml` com as variáveis já substituídas |
| `docker compose exec db psql -U app -d app -c "\dt"` | lista as tabelas do Postgres |

**`up` × `exec` × `run`:** `up -d` liga o container principal (todo dia). `exec` trabalha dentro dele (o tempo todo). `run --rm` cria um container avulso quando não há nada ligado (raramente, como no `startproject` inicial).

### Django

| No **container** (Dev Container) | No **WSL** | O que faz |
|---|---|---|
| `python manage.py runserver 0.0.0.0:8000` | (o `up` já faz) | servidor de desenvolvimento |
| `python manage.py migrate` | `docker compose exec web python manage.py migrate` | cria/atualiza as tabelas |
| `python manage.py makemigrations` | `docker compose exec web python manage.py makemigrations` | gera migrations a partir dos models |
| `python manage.py showmigrations` | `docker compose exec web python manage.py showmigrations` | mostra quais migrations já rodaram |
| `python manage.py createsuperuser` | `docker compose exec web python manage.py createsuperuser` | cria o usuário do `/admin` |
| `python manage.py startapp nome` | `docker compose exec web python manage.py startapp nome` | cria um app |
| `python manage.py shell` | `docker compose exec web python manage.py shell` | terminal Python com o projeto carregado |
| `python manage.py test` | `docker compose exec web python manage.py test` | roda os testes |
| `python -m django --version` | `docker compose exec web python -m django --version` | versão do Django |

### VS Code

| Atalho / comando | O que faz |
|---|---|
| `Ctrl+'` | abre o terminal integrado |
| `Ctrl+S` | salva (um **●** na aba = alterações não salvas) |
| `F1` → **Dev Containers: Reopen in Container** | abre o VS Code dentro do container |
| `F1` → **Dev Containers: Reopen Folder in WSL** | volta para o modo WSL |
| `F1` → **Dev Containers: Rebuild Container** | reconstrói o ambiente (após mudar `Dockerfile` ou `devcontainer.json`) |
| `Ctrl` + clique | vai para a definição (inclusive no código do Django) |

---

## 7. Tradutor dos comandos do curso

O curso não usa Docker. Regra geral: **tudo que é `python ...` roda dentro do container**.

| O curso diz | Você faz |
|---|---|
| `python -m venv venv` / `activate` | **ignore**: o container já é o ambiente isolado |
| `pip install pacote` | adicione o pacote no `requirements.txt` e rode `docker compose up -d --build` (ou **Rebuild Container**) |
| `python manage.py runserver` | `docker compose up -d` (o servidor já sobe sozinho) |
| `django-admin startproject` | já foi feito (`config/`). Não rode de novo |
| `python manage.py qualquer-coisa` | no Dev Container: igual ao curso. No WSL: com `docker compose exec web` na frente |
| configurar SQLite / `db.sqlite3` | você usa Postgres: pule essa parte |

---

## 8. Como o projeto foi construído (ordem dos módulos)

| # | Módulo | O que você aprendeu |
|---|---|---|
| 1 | Docker na prática | imagem × container, `docker run`, `--rm` |
| 1.5 | Git | `init`, `.gitignore`, commit, padrão de mensagens |
| 1.6 | SSH com o GitHub | par de chaves, fingerprint, remote com URL SSH, primeiro push |
| 2 | Dockerfile | `FROM`, `WORKDIR`, `COPY`, `RUN`, `CMD`, cache de camadas |
| 3 | Volumes e servidor | `startproject` pelo container, bind mount, `--user`, `-p`, `0.0.0.0` |
| 4 | Docker Compose | `compose.yaml`, `up`/`down`/`exec`/`logs`, migrations |
| 5 | Postgres + `.env` | segundo serviço, healthcheck, volume nomeado, `settings.py` lendo o ambiente |
| 7 | Dev Container | usuário não-root, multi-stage (`dev`), VS Code dentro do container |
| 6 | Máquina nova | repetir tudo em outro PC e fechar o ciclo trabalho ↔ casa |

---

## 9. Erros que já apareceram (e a solução)

| Erro / sintoma | Causa | Solução |
|---|---|---|
| `fatal: not a git repository` | comando rodado fora da pasta do projeto, ou sem `git init` | `cd` para a pasta do projeto. Se for novo, `git init` |
| Pede usuário e senha no push; `Password authentication is not supported` | remote com URL **HTTPS** | `git remote set-url origin git@github.com:USUARIO/REPO.git` |
| `Permission denied (publickey)` | chave pública não cadastrada (ou cadastrada em outra conta) | cadastre o conteúdo do `.pub` em Settings → SSH keys. Depure com `ssh -vT git@github.com` |
| Push com `rejected` / `fetch first` | o GitHub tem commits que você não tem (ex.: README criado no site) | `git pull` antes do push |
| `the Dockerfile cannot be empty` | arquivo não salvo | Ctrl+S (procure o ● na aba) |
| `docker run` não mostra nada | faltou o `CMD`; o container herdou o da imagem base | adicione o `CMD`. Confira com `docker inspect ... --format '{{.Config.Cmd}}'` |
| `unable to find user (id -u)` | faltou o `$` em `$(id -u)` | use `"$(id -u):$(id -g)"`. Teste com `echo` |
| `Command 'note' not found` | digitação: o comando é `code` | `code .`. **Não** instale o pacote `note` |
| Página não abre, mas o servidor está rodando | faltou o `-p 8000:8000` (ou o `ports:`) | publique a porta |
| Aviso vermelho `unapplied migration(s)` | tabelas ainda não criadas | `migrate` |
| `whoami` responde `root` | faltou o `USER app` no Dockerfile | adicione `USER app` depois do `pip install` e rode `up -d --build` |
| `error: cannot run ssh: No such file or directory` (no container) | a imagem não tinha o cliente SSH | estágio `dev` com `openssh-client` |
| `target stage "dev" could not be found` | o Dockerfile não tem `FROM base AS dev` (ou não foi salvo, ou o nome difere) | `grep -n FROM Dockerfile` e corrija |
| `An error occurred setting up the container` (VS Code) | a causa real está mais acima no log | rode `docker compose up -d --build` no WSL e leia o **primeiro** erro. Valide o JSON: `python3 -m json.tool .devcontainer/devcontainer.json` |
| `cp: cannot stat '.env.example'` | o arquivo tem outro nome (`.env.exemple`) | `git mv .env.exemple .env.example`, commit e push |
| `.env` com `xxx` usado no primeiro `up` | o Postgres criou o banco com valores errados | corrija o `.env`, `docker compose down -v`, `docker compose up -d --build`, `migrate`, `createsuperuser` |
| `password authentication failed` | banco criado com outros valores | mesma solução da linha anterior |
| `KeyError: 'NOME_DA_VARIAVEL'` no `docker compose logs web` | variável faltando ou com nome errado no `.env` | confira os nomes com o `settings.py` |
| `python manage.py ...` dá erro e o `whoami` responde seu usuário | você está no WSL, não no container | use `docker compose exec web python manage.py ...` ou abra o Dev Container |
| `Cannot connect to the Docker daemon` | Docker Desktop ainda iniciando (ou fechado) | abra o Docker Desktop e espere a baleia parar |
| `docker: command not found` no Ubuntu | integração WSL desligada | Docker Desktop → Settings → Resources → WSL Integration |
| `port is already allocated` | outro programa usando a porta | pare o outro programa ou troque o lado esquerdo do `ports:` |
| Permission denied ao salvar no VS Code | arquivos criados com outro dono | `UID`/`GID` do `.env` iguais ao `id -u`/`id -g`, depois `up -d --build` |

**Método para qualquer erro novo:**

1. **Leia a mensagem.** Ela quase sempre diz o que faltou ou onde está o problema.
2. **Procure o primeiro erro**, não o último. Os seguintes costumam ser consequência dele.
3. **Isole:** rode o mesmo processo fora do VS Code (no terminal do WSL), onde a saída é mais limpa.
4. **Confira o óbvio:** arquivo salvo? pasta certa? `whoami` certo? digitação?

---

## 10. Checklist de coisas fáceis de esquecer

- [ ] Docker Desktop **aberto** antes de qualquer comando `docker`.
- [ ] Estou na pasta do projeto? (`pwd`)
- [ ] Estou no WSL ou no container? (`whoami`)
- [ ] Arquivo **salvo** (sem ● na aba)?
- [ ] `git pull` ao chegar, `git push` ao sair.
- [ ] Mudou `requirements.txt` ou `Dockerfile`? → `--build`.
- [ ] Trouxe migrations novas? → `migrate`.
- [ ] `git status` antes do commit: o `.env` **nunca** pode aparecer.
- [ ] `.env` conferido (sem `xxx`) **antes** do primeiro `up` numa máquina nova.
- [ ] `down` no dia a dia; `down -v` **só** para apagar o banco de propósito.
- [ ] URL do remote sempre **SSH** (`git@github.com:...`).
- [ ] Conferir o fingerprint antes do `yes` na primeira conexão SSH.
- [ ] Uma chave SSH **por máquina**; a privada nunca sai dela.
- [ ] Projetos em `~/projetos`, nunca em `/mnt/c`.

---

## 11. Pendências encontradas no repositório

Itens vistos no estado atual do repositório, ainda a corrigir:

1. **O arquivo de exemplo ainda se chama `.env.exemple`.** Na máquina nova, o `cp .env.example .env` falha.
   ```bash
   git mv .env.exemple .env.example
   ```
2. **O `.env.example` só tem `xxx`.** Recomendado: deixar os valores de desenvolvimento da seção 3, com placeholder só na `DJANGO_SECRETKEY`.
3. **O `.gitignore` só tem `.env`**, e por isso arquivos gerados pelo Python (`config/__pycache__/*.pyc`) já foram parar no repositório. Acrescente ao `.gitignore`:
   ```
   __pycache__/
   *.pyc
   db.sqlite3
   ```
   E tire do Git os que já foram commitados (eles continuam no disco):
   ```bash
   git rm -r --cached config/__pycache__
   ```
4. Depois dos três itens: `git add .`, `git commit -m "chore: corrige .env.example e .gitignore"`, `git push`.
