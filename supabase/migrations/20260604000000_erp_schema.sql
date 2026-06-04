-- Create custom types
CREATE TYPE public.account_type AS ENUM ('Asset', 'Liability', 'Equity', 'Revenue', 'Expense');
CREATE TYPE public.normal_balance_type AS ENUM ('debit', 'credit');
CREATE TYPE public.journal_entry_status AS ENUM ('Draft', 'Pending Approval', 'Posted', 'Rejected');
CREATE TYPE public.entry_type_enum AS ENUM ('debit', 'credit');

-- 1. System Settings (for Base Currency)
CREATE TABLE public.system_settings (
    key VARCHAR(50) PRIMARY KEY,
    value VARCHAR(255) NOT NULL,
    description TEXT,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT (now() AT TIME ZONE 'utc')
);

INSERT INTO public.system_settings (key, value, description) VALUES 
('base_currency', 'IDR', 'The default base currency for the ERP system');

-- 2. Multi-Currency Support
CREATE TABLE public.currencies (
    code VARCHAR(3) PRIMARY KEY, -- e.g., USD, IDR
    name VARCHAR(100) NOT NULL,
    symbol VARCHAR(10),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT (now() AT TIME ZONE 'utc')
);

INSERT INTO public.currencies (code, name, symbol) VALUES 
('IDR', 'Indonesian Rupiah', 'Rp'),
('USD', 'US Dollar', '$'),
('EUR', 'Euro', '€');

CREATE TABLE public.exchange_rates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    currency_code VARCHAR(3) REFERENCES public.currencies(code) ON DELETE CASCADE,
    date DATE NOT NULL,
    rate NUMERIC(15, 6) NOT NULL, -- Rate against the base currency
    created_at TIMESTAMP WITH TIME ZONE DEFAULT (now() AT TIME ZONE 'utc'),
    UNIQUE(currency_code, date)
);

-- 3. User Management & RBAC
CREATE TABLE public.roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(50) UNIQUE NOT NULL,
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT (now() AT TIME ZONE 'utc')
);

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

CREATE TABLE public.approval_workflows (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    transaction_type VARCHAR(100) NOT NULL,
    min_amount NUMERIC(15, 2) NOT NULL DEFAULT 0,
    max_amount NUMERIC(15, 2), 
    required_role_id UUID REFERENCES public.roles(id) ON DELETE RESTRICT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT (now() AT TIME ZONE 'utc')
);

-- 4. Taxation (Forward declaration of accounts via a temporary column if needed, but we will reference taxes in accounts instead)
-- We will create taxes table. It will need an account_id, which we'll add after accounts table is created using ALTER.
CREATE TABLE public.taxes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) NOT NULL,
    rate NUMERIC(5, 2) NOT NULL, -- e.g. 11.00 for 11%
    tax_account_id UUID, -- Will add foreign key after accounts table
    created_at TIMESTAMP WITH TIME ZONE DEFAULT (now() AT TIME ZONE 'utc')
);

-- 5. Chart of Accounts (COA)
CREATE TABLE public.accounts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(20) UNIQUE NOT NULL,
    name VARCHAR(255) NOT NULL,
    parent_id UUID REFERENCES public.accounts(id) ON DELETE RESTRICT,
    account_type public.account_type NOT NULL,
    normal_balance public.normal_balance_type NOT NULL,
    currency_code VARCHAR(3) REFERENCES public.currencies(code) ON DELETE RESTRICT, -- Null means any currency
    default_tax_id UUID REFERENCES public.taxes(id) ON DELETE SET NULL,
    is_header BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT (now() AT TIME ZONE 'utc'),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT (now() AT TIME ZONE 'utc')
);

-- Add the foreign key constraint to taxes now that accounts exists
ALTER TABLE public.taxes ADD CONSTRAINT fk_tax_account FOREIGN KEY (tax_account_id) REFERENCES public.accounts(id) ON DELETE RESTRICT;

-- 6. General Ledger
CREATE TABLE public.journal_entries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    reference_number VARCHAR(100) UNIQUE NOT NULL,
    description TEXT,
    entry_timestamp TIMESTAMP WITH TIME ZONE DEFAULT (now() AT TIME ZONE 'utc'), 
    transaction_date DATE NOT NULL,
    currency_code VARCHAR(3) REFERENCES public.currencies(code) ON DELETE RESTRICT NOT NULL,
    exchange_rate NUMERIC(15, 6) NOT NULL DEFAULT 1.0, -- Rate at transaction time
    tag VARCHAR(100), 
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
    amount NUMERIC(15, 2) NOT NULL, -- Amount in transaction currency
    base_amount NUMERIC(15, 2) NOT NULL, -- Amount calculated in base currency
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
