# Backend — Assistente Inteligente para Idosos

API REST em **NestJS + PostgreSQL + Prisma**.
Consome pelo app Flutter em `lib/services/api_service.dart`.

---

## Pré-requisitos

| Ferramenta | Versão mínima |
|---|---|
| Node.js | 20.x |
| npm | 10.x |
| PostgreSQL | 14+ |

---

## Setup em 5 passos

### 1. Instalar dependências

```bash
cd backend
npm install
```

### 2. Configurar variáveis de ambiente

```bash
cp .env.example .env
```

Edite o `.env` e configure:

```env
# Sua string de conexão PostgreSQL
DATABASE_URL="postgresql://postgres:SUA_SENHA@localhost:5432/assistente_idosos"

# Segredo JWT — gere um forte:
# node -e "console.log(require('crypto').randomBytes(64).toString('hex'))"
JWT_SECRET="cole_aqui_o_segredo_gerado"

# Opcional — IA com OpenAI (sem isso usa respostas pré-definidas)
OPENAI_API_KEY=""
```

### 3. Criar o banco e aplicar as migrations

```bash
# Gera o cliente Prisma
npm run db:generate

# Cria as tabelas no banco
npm run db:migrate
```

### 4. Popular com dados de exemplo (opcional)

```bash
npm run db:seed
```

Isso cria:
- Usuário de teste: `familia@exemplo.com` / senha: `123456`
- Idoso João Silva com medicamentos, rotina, vacinas e consulta

### 5. Iniciar o servidor

```bash
# Desenvolvimento (hot reload)
npm run start:dev

# Produção
npm run build && npm start
```

O servidor sobe em `http://localhost:3000/api`

---

## Conectar o app Flutter

Abra `lib/services/api_service.dart` e altere:

```dart
// Emulador Android (acessa localhost da sua máquina):
static const _baseUrl = 'http://10.0.2.2:3000/api';

// Dispositivo físico (coloque o IP da sua máquina):
static const _baseUrl = 'http://192.168.1.100:3000/api';

// Produção:
static const _baseUrl = 'https://seu-dominio.com/api';
```

---

## Endpoints

| Método | Rota | Descrição | Auth |
|---|---|---|---|
| POST | `/api/auth/register` | Criar conta | ❌ |
| POST | `/api/auth/login` | Login | ❌ |
| POST | `/api/medications` | Cadastrar medicamento | ✅ |
| GET | `/api/medications/:elderlyId` | Listar medicamentos | ✅ |
| POST | `/api/medications/confirmation` | Confirmar tomada | ✅ |
| GET | `/api/routine/today?elderlyId=` | Rotina do dia | ✅ |
| POST | `/api/routine/confirm` | Confirmar item | ✅ |
| POST | `/api/routine/water` | Registrar copos de água | ✅ |
| POST | `/api/vaccines` | Registrar vacina | ✅ |
| GET | `/api/vaccines?elderlyId=` | Listar vacinas | ✅ |
| POST | `/api/appointments` | Agendar consulta | ✅ |
| GET | `/api/appointments?elderlyId=` | Listar consultas | ✅ |
| POST | `/api/emergency` | Acionar SOS | ✅ |
| POST | `/api/ai/chat` | Chat com IA | ✅ |

---

## Deploy em produção (Railway / Render / VPS)

### Railway (mais simples)
1. Crie conta em [railway.app](https://railway.app)
2. Novo projeto → Deploy from GitHub
3. Adicione PostgreSQL como serviço
4. Configure as variáveis de ambiente no painel
5. Railway detecta o `package.json` e faz deploy automático

### Render
1. Crie conta em [render.com](https://render.com)
2. New Web Service → conecte o repositório
3. Build command: `npm install && npm run build && npm run db:deploy`
4. Start command: `npm start`
5. Adicione PostgreSQL como serviço separado

---

## Assistente IA

O assistente funciona em **dois modos**:

**Modo Offline** (sem `OPENAI_API_KEY`):
Respostas pré-definidas baseadas no contexto do idoso (medicamentos, consultas).
Funciona sem custo, ideal para testes.

**Modo OpenAI** (com `OPENAI_API_KEY`):
Respostas geradas pelo GPT-4o-mini com contexto completo do idoso.
Custo estimado: ~$0,001 por mensagem.
Crie sua chave em [platform.openai.com](https://platform.openai.com/api-keys).
