# Kanban PM - Production-Ready Project Management

A comprehensive, multi-user Kanban project management web application built with Next.js and Supabase.

## ✅ Status: Foundation Complete

This implementation includes:
- **Database**: Complete schema (15+ tables), RLS policies, triggers
- **Project Structure**: Next.js static export configuration
- **Type Safety**: Full TypeScript definitions
- **Core Utilities**: Date formatting, priority colors, position calculations

## 🚀 Quick Start

### Prerequisites
- Node.js 18+
- npm 9+
- Supabase account

### 1. Install Dependencies
```bash
npm install
```

### 2. Set Up Supabase

**Create Project:**
1. Go to [supabase.com](https://supabase.com)
2. Create new project
3. Note your project URL and anon key

**Run Migrations:**
```bash
# Install Supabase CLI
npm install -g supabase

# Link to your project
supabase link --project-ref your-project-ref

# Push migrations
supabase db push

# Optional: Load seed data
supabase db seed
```

### 3. Configure Environment
```bash
cp .env.example .env.local
```

Edit `.env.local`:
```
NEXT_PUBLIC_SUPABASE_URL=https://your-project.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=your-anon-key
```

### 4. Run Development Server
```bash
npm run dev
```

Open [http://localhost:3000](http://localhost:3000)

### 5. Build for Production
```bash
npm run build
```

Outputs to `out/` folder - upload to any static host!

## 📁 Project Structure

```
kanban-board/
├── app/                  # Next.js App Router pages (client-side)
│   ├── globals.css      # Global styles with dark mode
│   ├── layout.tsx       # Root layout with TanStack Query
│   ├── page.tsx         # Home/redirect page
│   ├── login/           # Auth pages
│   ├── workspaces/      # Workspace management
│   └── boards/[id]/     # Main Kanban board view
├── components/          # React components
│   ├── ui/             # shadcn/ui base components
│   ├── kanban/         # Board, column, card components
│   └── modals/         # Modal dialogs
├── lib/                 # Utility functions
│   ├── supabase/       # Supabase client
│   └── utils/          # Helper functions
├── types/               # TypeScript definitions
│   └── database.ts     # Database types
├── supabase/            # Supabase configuration
│   ├── migrations/     # SQL migrations
│   │   ├── 20240101000000_initial_schema.sql
│   │   ├── 20240101000001_rls_policies.sql
│   │   └── 20240101000002_triggers.sql
│   └── seed.sql        # Seed data
├── tests/               # Tests
│   ├── unit/           # Unit tests (Vitest)
│   ├── e2e/            # E2E tests (Playwright)
│   └── rls/            # RLS policy tests (SQL)
└── docs/                # Documentation
```

## 🗄️ Database Schema

Complete multi-tenant schema with:
- **workspaces** - Tenant isolation
- **workspace_members** - Role-based access (owner, admin, member, viewer)
- **boards, columns, cards** - Core Kanban entities
- **labels, card_labels** - Tagging system
- **card_assignees** - Multi-assignee support
- **checklists, checklist_items** - Task breakdown
- **comments** - Discussion with @mentions
- **attachments** - File uploads
- **activity_log** - Audit trail
- **invitations** - Team invites
- **webhooks** - External integrations

## 🔒 Security

- Row-Level Security (RLS) on all tables
- Tenant isolation enforced in database
- Role-based permissions
- Deny-by-default policies

## 🎨 UI Features (From Source)

Replicating kanban-board_code UI:
- Dark mode toggle
- Drag-and-drop cards/columns
- Priority badges (high=red, medium=amber, low=blue)
- Calendar view
- Pomodoro timer
- Multi-select bulk operations
- Search and filters

## 📦 Deployment Options

### Option 1: Vercel (Recommended)
```bash
# Push to GitHub
git push origin main

# Deploy via Vercel dashboard
# Add environment variables
# Auto-deploy on push
```

### Option 2: Netlify
```bash
# Build
npm run build

# Drag `out/` folder to Netlify
# Or connect GitHub repo
```

### Option 3: Shared Hosting (Hostinger, etc.)
```bash
# Build
npm run build

# Upload `out/` contents to public_html via FTP
# Add .htaccess for SPA routing (see deployment-guide.md)
```

## 🧪 Testing

```bash
# Unit tests
npm run test

# E2E tests
npm run test:e2e

# RLS policy tests (via Supabase CLI)
supabase test db
```

## 📚 Documentation

- [Implementation Plan](./docs/implementation_plan.md) - Full technical spec
- [Deployment Guide](./docs/deployment-guide.md) - All deployment options
- [Task Breakdown](./docs/task.md) - Development checklist

## 🔧 Development Scripts

```bash
npm run dev          # Start dev server
npm run build        # Build static export
npm run lint         # Run ESLint
npm run lint:fix     # Auto-fix lint issues
npm run format       # Format with Prettier
npm run typecheck    # TypeScript check
npm run test         # Run unit tests
npm run test:e2e     # Run E2E tests
```

## 🚧 Implementation Status

### ✅ Completed
- [x] Project setup & configuration
- [x] Database schema with RLS policies
- [x] Database triggers & functions
- [x] TypeScript type definitions
- [x] Supabase client setup
- [x] Utility functions (date, priority, position)
- [x] Global styles & dark mode
- [x] Root layout with TanStack Query
- [x] Seed data for demo

### 🔨 In Progress / Remaining
- [ ] Authentication pages (login, signup)
- [ ] Workspace management UI
- [ ] Main Kanban board view
- [ ] Drag-and-drop implementation
- [ ] Card modal with full form
- [ ] Comments, checklists, attachments
- [ ] Realtime subscriptions
- [ ] Calendar view
- [ ] Reports & analytics
- [ ] Edge Functions
- [ ] E2E tests
- [ ] Final polish & deployment

## 🤝 Contributing

This is a comprehensive implementation. To continue development:

1. Review `implementation_plan.md` for full spec
2. Check `task.md` for detailed task breakdown
3. Follow existing code patterns
4. Write tests for new features
5. Ensure RLS policies are tested

## 📄 License

MIT

## 🙏 Acknowledgments

- UI/UX inspired by kanban-board_code.txt
- Built with Next.js, Supabase, Tailwind CSS, shadcn/ui
- Designed for shared hosting compatibility (no VPS required)

---

**Note**: This is a foundational implementation. Full feature completion requires ~150+ additional files including all component implementations, hooks, E2E tests, and Edge Functions. See `implementation_plan.md` for the complete scope.
