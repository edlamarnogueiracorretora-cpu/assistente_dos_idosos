# 📱 Assistente Idosos — Guia Completo de Instalação

## Visão geral da arquitetura

```
┌─────────────────────────────────────────────────────┐
│                    GitHub                           │
│  ┌──────────────┐    Push/Tag    ┌───────────────┐  │
│  │   seu código  │──────────────▶│ GitHub Actions│  │
│  └──────────────┘                └───────┬───────┘  │
└─────────────────────────────────────────┼───────────┘
                                          │ Build APK/AAB
                              ┌───────────▼───────────┐
                              │      Google Play       │
                              └───────────────────────┘
┌─────────────────────────────────────────────────────┐
│                   Supabase                          │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────┐  │
│  │  PostgreSQL  │  │     Auth     │  │ Realtime │  │
│  │  (14 tables) │  │  (JWT/email) │  │ (alerts) │  │
│  └──────────────┘  └──────────────┘  └──────────┘  │
│  ┌──────────────────────────────────────────────┐   │
│  │    Edge Function: ai-chat (OpenAI GPT-4o)    │   │
│  └──────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────┘
```

---

## PARTE 1 — Supabase (Backend)

### 1.1 Criar projeto

1. Acesse [https://supabase.com](https://supabase.com) e faça login
2. Clique em **New Project**
3. Preencha:
   - **Name:** `assistente-idosos`
   - **Database Password:** anote em local seguro
   - **Region:** South America (São Paulo)
4. Aguarde ~2 minutos até o projeto estar pronto

### 1.2 Executar o schema SQL

1. No painel do Supabase, clique em **SQL Editor** (ícone de terminal)
2. Clique em **New query**
3. Abra o arquivo `supabase/migrations/001_schema_completo.sql`
4. Cole o conteúdo completo e clique em **Run** (▶)
5. Confirme que aparece "Success. No rows returned"

### 1.3 Configurar autenticação

1. Vá em **Authentication → Providers**
2. Confirme que **Email** está habilitado
3. Em **Authentication → Email Templates**, personalize os e-mails se quiser (em português)
4. Em **Authentication → URL Configuration**, adicione:
   - Site URL: `https://seu-app.com` (ou `http://localhost` em dev)
   - Redirect URLs: `assistenteidosos://login-callback`

### 1.4 Habilitar Realtime (alertas ao vivo)

1. Vá em **Database → Replication**
2. Confirme que `alerts` e `emergency_events` estão na publicação `supabase_realtime`
   (o SQL já faz isso automaticamente)

### 1.5 Copiar credenciais

1. Vá em **Settings → API**
2. Copie:
   - **Project URL** → ex: `https://abcdefgh.supabase.co`
   - **anon public** key → ex: `eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...`

### 1.6 Deploy da Edge Function (IA)

Pré-requisito: instalar Supabase CLI

```bash
# Instalar CLI
npm install -g supabase

# Login
supabase login

# Link ao projeto (substitua pelo seu project-id)
supabase link --project-ref SEU_PROJECT_ID

# Configurar chave da OpenAI
supabase secrets set OPENAI_API_KEY=sk-proj-...

# Deploy da função
supabase functions deploy ai-chat
```

> Se não quiser usar OpenAI, a IA retornará respostas genéricas mas o app funcionará normalmente.

---

## PARTE 2 — Flutter (Frontend)

### 2.1 Pré-requisitos

| Ferramenta | Versão | Download |
|---|---|---|
| Flutter SDK | 3.44.8 | [flutter.dev](https://flutter.dev) |
| Android Studio | Meerkat+ | [developer.android.com](https://developer.android.com/studio) |
| Java JDK | 17 ou 21 | incluso no Android Studio |
| Git | qualquer | [git-scm.com](https://git-scm.com) |

Verifique a instalação:
```bash
flutter doctor -v
```
Todos os itens devem estar ✓.

### 2.2 Configurar credenciais Supabase no app

Abra `app/lib/config/supabase_config.dart` e substitua:

```dart
static const supabaseUrl  = 'https://SEU_PROJETO.supabase.co';
static const supabaseAnon = 'SUA_ANON_KEY_AQUI';
```

pelos valores copiados no passo 1.5.

### 2.3 Instalar dependências

```bash
cd app
flutter pub get
```

### 2.4 Rodar em modo desenvolvimento

```bash
# Emulador (Android Studio → Device Manager → Start)
flutter run

# Dispositivo físico conectado por USB (habilite Depuração USB)
flutter run
```

---

## PARTE 3 — GitHub (Versionamento + CI/CD)

### 3.1 Criar repositório

```bash
# No terminal, na pasta raiz do projeto (onde está app/, supabase/, docs/)
git init
git add .
git commit -m "feat: projeto inicial Assistente Idosos"

# Crie o repositório em github.com → New repository
# Depois:
git remote add origin https://github.com/SEU_USUARIO/assistente-idosos.git
git push -u origin main
```

### 3.2 Configurar Secrets do GitHub

Vá em **GitHub → seu repositório → Settings → Secrets and variables → Actions**

Adicione os seguintes secrets:

| Secret | Valor | Como obter |
|---|---|---|
| `SUPABASE_URL` | URL do projeto Supabase | Settings → API |
| `SUPABASE_ANON_KEY` | Chave anon pública | Settings → API |
| `KEYSTORE_BASE64` | Keystore em base64 | ver seção 3.3 |
| `KEYSTORE_PASSWORD` | Senha do keystore | você definiu |
| `KEY_PASSWORD` | Senha da chave | você definiu |
| `KEY_ALIAS` | Alias da chave | você definiu |

### 3.3 Gerar e codificar o Keystore

```bash
# 1. Gerar keystore (execute uma única vez, guarde o arquivo com segurança)
keytool -genkey -v \
  -keystore upload-keystore.jks \
  -storetype JKS -keyalg RSA -keysize 2048 \
  -validity 10000 -alias upload

# 2. Codificar em base64 para o GitHub Secret
# Linux/macOS:
base64 -i upload-keystore.jks | tr -d '\n'

# Windows (PowerShell):
[Convert]::ToBase64String([IO.File]::ReadAllBytes("upload-keystore.jks"))

# 3. Cole o resultado no secret KEYSTORE_BASE64
```

### 3.4 Fluxo de releases

```bash
# Para gerar APK de release + AAB + GitHub Release automático:
git tag v1.0.0
git push origin v1.0.0

# O GitHub Actions vai:
# 1. Rodar análise e testes
# 2. Assinar o APK com seu keystore
# 3. Criar release no GitHub com APK e AAB prontos
```

---

## PARTE 4 — Google Play

### 4.1 Criar conta de desenvolvedor

1. Acesse [play.google.com/console](https://play.google.com/console)
2. Pague a taxa única de USD 25
3. Complete o perfil do desenvolvedor

### 4.2 Criar o aplicativo

1. Clique em **Criar app**
2. Preencha:
   - Nome: `Assistente Idosos`
   - Idioma padrão: Português (Brasil)
   - Tipo: Aplicativo
   - Gratuito/Pago: conforme seu modelo
3. Aceite as políticas

### 4.3 Configurar a loja

Em **Presença na Play Store → Ficha principal da loja**:

- **Título:** Assistente Idosos
- **Descrição curta:** Cuidado inteligente para idosos e suas famílias
- **Descrição completa:** (veja template abaixo)
- **Ícone:** PNG 512×512 (use `assets/icons/app_icon.png` redimensionado)
- **Screenshots:** ao menos 2 capturas de tela do app

**Template de descrição:**
```
O Assistente Idosos é um aplicativo de cuidado inteligente que conecta idosos às suas famílias com segurança e carinho.

✅ Lembretes de medicamentos com confirmação
💧 Controle de hidratação diária
📅 Agenda de consultas médicas
💉 Histórico de vacinas
🚨 Botão SOS de emergência
🤖 Assistente com inteligência artificial
👨‍👩‍👧 Painel familiar em tempo real

Desenvolvido pensando no idoso: letras grandes, navegação simples e linguagem humana.
```

### 4.4 Classificações e políticas

1. Em **Política e apps → Política de privacidade**, adicione uma URL com sua política
2. Em **Classificações de conteúdo**, responda o questionário (resultado esperado: Livre)
3. Em **Acesso ao app**, informe se há login (sim, há)

### 4.5 Enviar para teste interno

1. Em **Teste → Teste interno**, crie uma faixa
2. Adicione e-mails de testadores (você e sua equipe)
3. Em **Versões**, clique em **Criar nova versão**
4. Faça upload do arquivo `.aab` gerado pelo GitHub Actions
5. Clique em **Revisar e publicar**

### 4.6 Produção

Após validar com testadores internos:
1. Vá em **Produção → Criar nova versão**
2. Faça upload do AAB mais recente
3. Descreva as novidades da versão
4. Envie para revisão do Google (leva 1–3 dias)

---

## PARTE 5 — Referência rápida

### Comandos úteis

```bash
# Desenvolvimento
flutter run                          # roda no emulador/dispositivo
flutter run --release                # roda em modo release (sem debug)
flutter hot-reload                   # R no terminal durante flutter run

# Build
flutter build apk --debug            # APK debug (para testes)
flutter build apk --release          # APK release assinado
flutter build appbundle --release    # AAB para Play Store

# Qualidade
flutter analyze                      # analisa o código
flutter test                         # roda testes
dart format lib/                     # formata o código

# Supabase
supabase functions serve ai-chat     # testa Edge Function localmente
supabase db diff                     # vê diferenças no schema
supabase db push                     # aplica migrações pendentes
```

### Variáveis de ambiente

| Variável | Onde configurar | Descrição |
|---|---|---|
| `SUPABASE_URL` | `supabase_config.dart` + GitHub Secrets | URL do projeto |
| `SUPABASE_ANON_KEY` | `supabase_config.dart` + GitHub Secrets | Chave pública |
| `OPENAI_API_KEY` | Supabase Secrets | Chave para IA |
| Keystore | `android/key.properties` + GitHub Secrets | Assinatura do app |

### Estrutura do projeto

```
assistente-idosos/
├── app/                        ← Código Flutter
│   ├── lib/
│   │   ├── config/
│   │   │   └── supabase_config.dart   ← credenciais (não commitar!)
│   │   ├── models/models.dart
│   │   ├── screens/            ← 9 telas do app
│   │   ├── services/
│   │   │   ├── supabase_service.dart  ← toda lógica de backend
│   │   │   └── notification_service.dart
│   │   ├── theme/app_theme.dart
│   │   └── widgets/app_widgets.dart
│   └── android/                ← configurações Android
│
├── supabase/
│   ├── migrations/
│   │   └── 001_schema_completo.sql    ← execute no Supabase SQL Editor
│   └── functions/
│       └── ai-chat/index.ts           ← Edge Function da IA
│
├── .github/
│   └── workflows/build.yml            ← CI/CD automático
│
└── docs/
    └── INSTALACAO.md                  ← este arquivo
```

---

## Suporte

Dúvidas sobre:
- **Supabase:** [supabase.com/docs](https://supabase.com/docs)
- **Flutter:** [flutter.dev/docs](https://flutter.dev/docs)
- **Google Play:** [support.google.com/googleplay/android-developer](https://support.google.com/googleplay/android-developer)
- **GitHub Actions:** [docs.github.com/actions](https://docs.github.com/actions)
