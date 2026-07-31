# 💙 Assistente Inteligente para Idosos

> Plataforma digital de assistência inteligente para idosos — app Flutter + Supabase + IA

[![Flutter](https://img.shields.io/badge/Flutter-3.44-blue?logo=flutter)](https://flutter.dev)
[![Supabase](https://img.shields.io/badge/Supabase-2.x-green?logo=supabase)](https://supabase.com)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

---

## 📋 Índice

1. [Sobre o projeto](#sobre)
2. [Funcionalidades](#funcionalidades)
3. [Stack tecnológica](#stack)
4. [Estrutura do repositório](#estrutura)
5. [Pré-requisitos](#prerequisitos)
6. [Instalação e configuração](#instalacao)
7. [Configurar Supabase](#supabase)
8. [Executar o app](#executar)
9. [Gerar APK e AAB](#build)
10. [Assinar o APK](#assinar)
11. [GitHub e CI/CD](#github)
12. [Publicar na Google Play](#play)
13. [Gerar novas versões](#versoes)
14. [Arquitetura](#arquitetura)
15. [Contribuindo](#contribuindo)

---

## <a name="sobre"></a>💡 Sobre o projeto

Aplicativo mobile que ajuda idosos a manterem autonomia e segurança no dia a dia, oferecendo:
- Lembretes inteligentes de medicamentos
- Controle de rotina com checklist diário
- Contador de hidratação conforme prescrição médica
- Botão SOS com notificação para familiares
- Assistente IA para conversação e dúvidas
- Painel para familiares acompanharem remotamente

---

## <a name="funcionalidades"></a>✅ Funcionalidades

| Módulo | Funcionalidades |
|---|---|
| **Auth** | Cadastro, login, recuperação de senha, confirmação de e-mail |
| **Medicamentos** | Cadastro, lembretes agendados, confirmação "Tomei/Pulei/Lembrar depois" |
| **Rotina** | Checklist diário por período (manhã/tarde/noite), progresso visual |
| **Hidratação** | Contador de copos com meta configurável, lembretes automáticos |
| **Saúde** | Histórico de vacinas, agenda de consultas |
| **Emergência** | Botão SOS com animação pulsante, registro e notificação |
| **Assistente IA** | Chat com OpenAI GPT-4o-mini + fallback offline |
| **Painel Familiar** | Dashboard com métricas do dia, alertas, histórico |
| **Perfil** | Foto de perfil via Supabase Storage, edição de dados |

---

## <a name="stack"></a>🛠 Stack tecnológica

| Camada | Tecnologia | Versão |
|---|---|---|
| App mobile | Flutter | 3.44.x |
| Linguagem | Dart | 3.12+ |
| Estado | Riverpod | ^2.6 |
| Navegação | GoRouter | ^14 |
| Backend/Auth | Supabase | ^2.8 |
| Banco de dados | PostgreSQL (Supabase) | 15 |
| IA | OpenAI GPT-4o-mini | — |
| Notificações | flutter_local_notifications | ^21 |
| Segurança local | flutter_secure_storage | ^9 |
| CI/CD | GitHub Actions | — |

---

## <a name="estrutura"></a>📁 Estrutura do repositório

```
assistente_idosos/
├── app/                          Flutter app (Clean Architecture)
│   ├── android/                  Configurações Android nativas
│   ├── ios/                      Configurações iOS
│   ├── assets/                   Imagens, ícones, traduções (l10n)
│   └── lib/
│       ├── core/                 Compartilhado: tema, router, erros, widgets
│       ├── data/                 Implementações: datasources, models, repos
│       ├── domain/               Regras de negócio: entities, repos abstratos, usecases
│       ├── presentation/         UI: screens, providers (Riverpod), widgets
│       └── services/             Notificações locais
├── database/
│   ├── migrations/               SQL das tabelas, índices, triggers
│   ├── seeds/                    Dados iniciais de desenvolvimento
│   ├── sql/                      Queries avulsas úteis
│   └── functions/                Supabase Edge Functions (TypeScript/Deno)
├── docs/                         Documentação técnica
├── .github/workflows/            CI/CD com GitHub Actions
├── .env.example                  Template de variáveis de ambiente
├── docker-compose.yml            Supabase local (desenvolvimento)
├── README.md
├── LICENSE
└── .gitignore
```

---

## <a name="prerequisitos"></a>⚙️ Pré-requisitos

| Ferramenta | Versão mínima | Link |
|---|---|---|
| Flutter SDK | 3.44.x | [flutter.dev/docs/get-started/install](https://flutter.dev/docs/get-started/install) |
| Android Studio | Meerkat (2024.3) | [developer.android.com/studio](https://developer.android.com/studio) |
| JDK | 17 ou 21 | incluído no Android Studio |
| Git | 2.x | [git-scm.com](https://git-scm.com) |

Opcional (para IA e deploy):
- Conta Supabase gratuita — [supabase.com](https://supabase.com)
- Chave OpenAI — [platform.openai.com](https://platform.openai.com/api-keys)

---

## <a name="instalacao"></a>🚀 Instalação e configuração

### 1. Clonar o repositório

```bash
git clone https://github.com/SEU_USUARIO/assistente-idosos.git
cd assistente-idosos
```

### 2. Configurar variáveis de ambiente

```bash
cp .env.example .env
```

Edite `.env` com suas credenciais do Supabase:

```env
SUPABASE_URL=https://xxxx.supabase.co
SUPABASE_ANON_KEY=eyJhbGci...
```

### 3. Instalar dependências Flutter

```bash
cd app
flutter pub get
```

### 4. Verificar ambiente

```bash
flutter doctor -v
```
Todos os itens Android devem estar ✓.

---

## <a name="supabase"></a>🗄️ Configurar Supabase

### Opção A — Supabase Cloud (recomendado)

1. Acesse [supabase.com/dashboard](https://supabase.com/dashboard) → **New project**
2. Escolha região: **South America (São Paulo)**
3. Anote **Project URL** e **anon key** em Settings → API

**Aplicar migrations (banco + RLS + storage):**

No **SQL Editor** do Dashboard, execute os arquivos em ordem:
```
database/migrations/001_extensions.sql
database/migrations/002_schema.sql
database/migrations/003_indexes.sql
database/migrations/004_functions.sql
database/migrations/005_triggers.sql
database/migrations/006_rls.sql
database/migrations/007_storage.sql
```

**Popular com dados de exemplo:**
```
database/seeds/001_seed.sql
```

Isso cria: `familia@teste.com` / senha: `123456`

### Opção B — Supabase local (Docker)

```bash
# Na raiz do projeto
docker-compose up -d

# Supabase rodará em http://localhost:54323
# URL: http://localhost:54321
# anon key: gerada automaticamente (ver output)
```

### Configurar no app

Edite `app/lib/core/constants/app_constants.dart`:
```dart
static const supabaseUrl = 'https://xxxx.supabase.co';
static const supabaseAnonKey = 'eyJ...';
```

Ou via `.env` (recomendado para produção):
```bash
# Build com variáveis de ambiente
flutter build apk --dart-define-from-file=../.env
```

---

## <a name="executar"></a>▶️ Executar o app

```bash
cd app

# Dispositivo/emulador conectado
flutter run

# Com variáveis de ambiente
flutter run --dart-define-from-file=../.env

# Listar dispositivos disponíveis
flutter devices
```

---

## <a name="build"></a>📦 Gerar APK e AAB

```bash
cd app

# Análise estática (deve passar sem erros)
flutter analyze

# Testes
flutter test

# APK debug (para testes rápidos)
flutter build apk --debug

# APK release (distribuição direta)
flutter build apk --release --dart-define-from-file=../.env
# Saída: build/app/outputs/flutter-apk/app-release.apk

# AAB release (para Google Play — obrigatório)
flutter build appbundle --release --dart-define-from-file=../.env
# Saída: build/app/outputs/bundle/release/app-release.aab
```

---

## <a name="assinar"></a>🔐 Assinar o APK

Obrigatório para publicar na Google Play.

### 1. Gerar keystore (apenas uma vez — guarde com segurança)

```bash
keytool -genkey -v \
  -keystore app/android/upload-keystore.jks \
  -storetype JKS \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -alias upload \
  -dname "CN=Assistente Idosos, OU=Mobile, O=SuaEmpresa, L=BH, ST=MG, C=BR"
```

### 2. Criar arquivo de assinatura

```bash
cat > app/android/key.properties << EOF
storePassword=SUA_SENHA_DO_KEYSTORE
keyPassword=SUA_SENHA_DA_CHAVE
keyAlias=upload
storeFile=../upload-keystore.jks
EOF
```

⚠️ **Nunca commite `upload-keystore.jks` ou `key.properties`** — já estão no `.gitignore`.

### 3. Build release assinado

```bash
cd app
flutter build appbundle --release --dart-define-from-file=../.env
```

---

## <a name="github"></a>🐙 GitHub e CI/CD

### Publicar no GitHub

```bash
# Na raiz do projeto (já tem git init)
git remote add origin https://github.com/SEU_USUARIO/assistente-idosos.git
git push -u origin main
```

### GitHub Actions (CI/CD automático)

O workflow `.github/workflows/ci.yml` executa a cada push na `main`:
- ✅ `flutter analyze`
- ✅ `flutter test`
- ✅ Gera APK debug
- ✅ Gera AAB release (se houver keystore nos Secrets)

**Configurar Secrets no GitHub** (Settings → Secrets and variables → Actions):
```
SUPABASE_URL         → URL do projeto Supabase
SUPABASE_ANON_KEY    → anon key pública
KEYSTORE_BASE64      → base64 do arquivo .jks (ver abaixo)
KEYSTORE_PASSWORD    → senha do keystore
KEY_PASSWORD         → senha da chave
KEY_ALIAS            → upload
```

**Gerar KEYSTORE_BASE64:**
```bash
base64 -w 0 app/android/upload-keystore.jks
```

---

## <a name="play"></a>🏪 Publicar na Google Play

1. Conta no Google Play Console (~$25 taxa única)
2. **Create app** → preencha nome, idioma, tipo, gratuidade
3. Complete a ficha: descrição em pt-BR, screenshots, ícone 512×512px
4. Publique uma **política de privacidade** (obrigatório — trata dados de saúde)
5. **Releases → Production → Create release** → upload do `.aab`
6. Preencha notas da versão e envie para revisão

**Declarações obrigatórias:**
- Dados de saúde no formulário de segurança de dados
- Justificativa para permissão de localização (SOS)
- Público-alvo: adultos responsáveis por idosos

---

## <a name="versoes"></a>🔄 Gerar novas versões

1. Atualize `version` em `app/pubspec.yaml`:
   ```yaml
   version: 1.1.0+2   # nome da versão + código (sempre crescente)
   ```
2. Atualize `CHANGELOG.md`
3. Commit e push:
   ```bash
   git add .
   git commit -m "release: v1.1.0"
   git tag v1.1.0
   git push origin main --tags
   ```
4. O CI/CD gera o AAB automaticamente
5. Faça upload do novo AAB no Google Play Console

---

## <a name="arquitetura"></a>🏛️ Arquitetura

### Clean Architecture (app/lib/)

```
┌─────────────────────────────────────────────────┐
│            Presentation Layer                    │
│   Screens → Providers (Riverpod) → Widgets       │
├─────────────────────────────────────────────────┤
│               Domain Layer                       │
│   Entities │ Repository Abstracts │ Use Cases    │
├─────────────────────────────────────────────────┤
│                Data Layer                        │
│   Models │ Datasources │ Repository Impls        │
├─────────────────────────────────────────────────┤
│                Core Layer                        │
│   Theme │ Router │ Errors │ Constants │ Widgets  │
└─────────────────────────────────────────────────┘
```

### Fluxo de dados

```
Screen → Provider (Riverpod) → UseCase → Repository (abstract)
                                              ↓
                                    RepositoryImpl → Datasource → Supabase
```

### Segurança

- **RLS ativo** em todas as tabelas do PostgreSQL
- Usuário só acessa dados de idosos vinculados a ele
- JWT validado em cada operação
- Secrets nunca hardcoded — sempre via `--dart-define-from-file`

---

## <a name="contribuindo"></a>🤝 Contribuindo

1. Fork o projeto
2. Crie uma branch: `git checkout -b feat/minha-feature`
3. Commit: `git commit -m "feat: descrição"`
4. Push: `git push origin feat/minha-feature`
5. Abra um Pull Request

### Padrão de commits (Conventional Commits)

```
feat:     nova funcionalidade
fix:      correção de bug
refactor: refatoração sem mudança de comportamento
docs:     documentação
test:     testes
chore:    configurações, CI/CD
release:  nova versão
```
