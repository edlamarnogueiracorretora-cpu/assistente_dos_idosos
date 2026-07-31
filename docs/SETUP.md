# Guia de Setup Completo

## 1. Pré-requisitos

| Ferramenta | Versão | Download |
|---|---|---|
| Flutter | 3.44.x | [flutter.dev](https://flutter.dev) |
| Android Studio | Meerkat+ | [developer.android.com](https://developer.android.com/studio) |
| JDK | 17 ou 21 | incluído no Android Studio |
| Supabase CLI | 1.x | `npm install -g supabase` |
| Node.js | 20.x | [nodejs.org](https://nodejs.org) |

---

## 2. Configurar Supabase

### 2a. Criar projeto
1. Acesse [supabase.com/dashboard](https://supabase.com/dashboard)
2. Clique em **New project**
3. Escolha nome, senha do banco e região (preferencialmente São Paulo: `sa-east-1`)
4. Aguarde o projeto inicializar (~2 minutos)

### 2b. Aplicar migrations (banco + RLS + storage)
```bash
# No terminal, dentro da pasta do projeto:
supabase login
supabase link --project-ref SEU_PROJECT_REF

# Aplica as migrations em ordem
supabase db push
```

Ou manualmente no **SQL Editor** do Supabase Dashboard:
1. Abra `supabase/migrations/001_schema.sql` e execute
2. Abra `supabase/migrations/002_rls.sql` e execute
3. Abra `supabase/migrations/003_storage.sql` e execute

### 2c. Dados de exemplo (desenvolvimento)
```bash
# No SQL Editor do Supabase:
# Execute o conteúdo de supabase/seed/seed.sql
```
Cria: `familia@teste.com` / senha: `123456`

### 2d. Copiar credenciais
No Dashboard → **Settings → API**:
- **Project URL** → `https://xxxx.supabase.co`
- **anon (public) key** → `eyJ...`

### 2e. Configurar autenticação por e-mail
Dashboard → **Authentication → Settings**:
- ✅ Enable email confirmations (para produção)
- Para desenvolvimento: desative para testar sem confirmar e-mail

---

## 3. Configurar o App Flutter

### 3a. Inserir credenciais do Supabase
Abra `app/lib/main.dart` e substitua:
```dart
await Supabase.initialize(
  url: 'https://SEU_PROJECT_REF.supabase.co',    // ← sua URL
  anonKey: 'SUA_ANON_KEY_AQUI',                   // ← sua anon key
);
```

### 3b. Instalar dependências
```bash
cd app
flutter pub get
```

### 3c. Verificar ambiente
```bash
flutter doctor -v
```
Todos os itens Android devem estar ✓.

---

## 4. Executar o app

```bash
cd app
flutter run          # modo debug no dispositivo conectado
flutter run -d emulator-5554  # num emulador específico
```

---

## 5. Gerar APK

```bash
cd app

# APK debug (para testes)
flutter build apk --debug

# APK release (distribuição direta)
flutter build apk --release
# Saída: build/app/outputs/flutter-apk/app-release.apk

# AAB (para Google Play)
flutter build appbundle --release
# Saída: build/app/outputs/bundle/release/app-release.aab
```

---

## 6. Assinar o APK (obrigatório para Play Store)

```bash
# Gerar keystore (apenas uma vez — guarde com segurança)
keytool -genkey -v \
  -keystore app/android/upload-keystore.jks \
  -storetype JKS -keyalg RSA -keysize 2048 \
  -validity 10000 -alias upload

# Criar app/android/key.properties
echo "storePassword=SUA_SENHA
keyPassword=SUA_SENHA_KEY
keyAlias=upload
storeFile=../upload-keystore.jks" > app/android/key.properties
```

⚠️ **Nunca commite `upload-keystore.jks` ou `key.properties`** — ambos estão no `.gitignore`.

---

## 7. Configurar IA (opcional)

Para usar o assistente com OpenAI em vez das respostas offline:

```bash
# No Dashboard Supabase → Settings → Edge Functions → Secrets:
OPENAI_API_KEY=sk-...
OPENAI_MODEL=gpt-4o-mini

# Deploy da Edge Function
supabase functions deploy ai-chat
```

---

## 8. Deploy em Produção

### Supabase (já está em produção ao criar o projeto)

### Opções de hospedagem adicionais
O Supabase já cuida de tudo: auth, banco, storage e edge functions.
Nenhum servidor adicional é necessário.

---

## Troubleshooting

### `supabase: command not found`
```bash
npm install -g supabase
```

### `flutter.sdk not set in local.properties`
Normal após clonar. O Flutter cria este arquivo automaticamente:
```bash
flutter pub get
```

### Erro de autenticação no app
- Verifique se URL e anon key estão corretos em `main.dart`
- Se o e-mail confirmation está ativo, confirme o e-mail antes de logar

### `PGRST116: multiple rows` ao buscar perfil
O trigger `handle_new_user` pode ter inserido perfil duplicado.
Execute no SQL Editor:
```sql
DELETE FROM public.profiles WHERE id IN (
  SELECT id FROM public.profiles GROUP BY id HAVING COUNT(*) > 1
  LIMIT 1
);
```
