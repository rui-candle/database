-- Create custom types
CREATE TYPE public.account_type AS ENUM ('Asset', 'Liability', 'Equity', 'Revenue', 'Expense');
CREATE TYPE public.normal_balance_type AS ENUM ('debit', 'credit');
CREATE TYPE public.journal_entry_status AS ENUM ('Draft', 'Pending Approval', 'Posted', 'Rejected');
CREATE TYPE public.entry_type_enum AS ENUM ('debit', 'credit');

-- 1. User Management & RBAC
CREATE TABLE public.roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(50) UNIQUE NOT NULL,
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT (now() AT TIME ZONE 'utc')
);

-- Profiles extending auth.users
CREATE TABLE public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    first_name VARCHAR(100),
    last_name VARCHAR(100),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT (now() AT TIME ZONE 'utc')
);

CREATE TABLE public.user_roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    role_id UUID REFERENCES public.roles(id) ON DELETE CASCADE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT (now() AT TIME ZONE 'utc'),
    UNIQUE(user_id, role_id)
);

-- 2. Dynamic Authorization Workflows
CREATE TABLE public.approval_workflows (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    transaction_type VARCHAR(100) NOT NULL,
    min_amount NUMERIC(15, 2) NOT NULL DEFAULT 0,
    max_amount NUMERIC(15, 2), -- NULL means no upper limit
    required_role_id UUID REFERENCES public.roles(id) ON DELETE RESTRICT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT (now() AT TIME ZONE 'utc')
);

-- 3. Chart of Accounts (COA)
CREATE TABLE public.accounts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(20) UNIQUE NOT NULL, -- e.g., 1000, 2000
    name VARCHAR(255) NOT NULL,
    parent_id UUID REFERENCES public.accounts(id) ON DELETE RESTRICT,
    account_type public.account_type NOT NULL,
    normal_balance public.normal_balance_type NOT NULL,
    is_header BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT (now() AT TIME ZONE 'utc'),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT (now() AT TIME ZONE 'utc')
);

-- 4. General Ledger
CREATE TABLE public.journal_entries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    reference_number VARCHAR(100) UNIQUE NOT NULL,
    description TEXT,
    entry_timestamp TIMESTAMP WITH TIME ZONE DEFAULT (now() AT TIME ZONE 'utc'), -- When it was actually input
    transaction_date DATE NOT NULL, -- When the transaction took place
    tag VARCHAR(100), -- Multipurpose code (e.g. project)
    status public.journal_entry_status DEFAULT 'Draft',
    created_by UUID REFERENCES auth.users(id),
    approved_by UUID REFERENCES auth.users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT (now() AT TIME ZONE 'utc'),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT (now() AT TIME ZONE 'utc')
);

CREATE TABLE public.journal_entry_lines (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    journal_entry_id UUID REFERENCES public.journal_entries(id) ON DELETE CASCADE,
    account_id UUID REFERENCES public.accounts(id) ON DELETE RESTRICT,
    amount NUMERIC(15, 2) NOT NULL,
    entry_type public.entry_type_enum NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT (now() AT TIME ZONE 'utc')
);

-- Indexes for performance
CREATE INDEX idx_accounts_parent_id ON public.accounts(parent_id);
CREATE INDEX idx_journal_entries_date ON public.journal_entries(transaction_date);
CREATE INDEX idx_journal_entry_lines_journal_entry_id ON public.journal_entry_lines(journal_entry_id);
CREATE INDEX idx_journal_entry_lines_account_id ON public.journal_entry_lines(account_id);

-- Insert standard roles
INSERT INTO public.roles (name, description) VALUES
('Admin', 'System Administrator with full access'),
('Accountant', 'Can post and approve journal entries'),
('Data Entry', 'Can draft journal entries but not post');
