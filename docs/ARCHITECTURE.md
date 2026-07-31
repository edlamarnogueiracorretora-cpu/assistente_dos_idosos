# Arquitetura do Sistema

## Visão Geral

```
┌─────────────────────────────────────────────────────────────┐
│                    App Flutter (Android/iOS)                  │
│                                                               │
│  Screens  ←→  SupabaseService  ←→  Supabase Flutter SDK     │
│                                                               │
└─────────────────────┬───────────────────────────────────────┘
                       │ HTTPS
┌─────────────────────▼───────────────────────────────────────┐
│                      SUPABASE                                 │
│                                                               │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌────────────┐  │
│  │   Auth   │  │ PostgREST│  │  Storage │  │    Edge    │  │
│  │(JWT+RLS) │  │ (REST API│  │(avatars) │  │ Functions  │  │
│  └──────────┘  └──────────┘  └──────────┘  └─────┬──────┘  │
│                      │                            │          │
│                ┌─────▼──────────────────────┐    │          │
│                │        PostgreSQL           │    │          │
│                │   (com RLS ativo em        │    │          │
│                │    todas as tabelas)        │    │          │
│                └────────────────────────────┘    │          │
└──────────────────────────────────────────────────┼──────────┘
                                                    │
                                          ┌─────────▼────────┐
                                          │  OpenAI API      │
                                          │  (opcional)      │
                                          └──────────────────┘
```

## Fluxo de Autenticação

```
App → supabase.auth.signInWithPassword()
    → Supabase Auth valida credenciais
    → Retorna JWT token
    → App armazena sessão automaticamente (supabase_flutter)
    → Todas as queries seguintes incluem o JWT
    → RLS verifica auth.uid() em cada query
```

## Row Level Security (RLS)

Cada tabela tem políticas que garantem:
- Usuário só vê dados do próprio idoso
- Familiar só acessa idosos vinculados a ele
- Cuidador acessa apenas idosos com permissão

## Estrutura de Camadas (app)

```
screens/          → UI, estado local, chamadas ao serviço
services/
  supabase_service.dart  → toda lógica de negócio + Supabase
  notification_service.dart → notificações locais agendadas
models/           → data classes puras
widgets/          → componentes reutilizáveis
theme/            → design system (cores, tipografia)
```
