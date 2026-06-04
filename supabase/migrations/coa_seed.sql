-- Top Level Accounts
INSERT INTO public.accounts (code, name, account_type, normal_balance, is_header) VALUES 
('1000', 'Assets', 'Asset', 'debit', true),
('2000', 'Liabilities', 'Liability', 'credit', true),
('3000', 'Equity', 'Equity', 'credit', true),
('4000', 'Revenue', 'Revenue', 'credit', true),
('5000', 'Expenses', 'Expense', 'debit', true);

-- Level 2 Accounts
INSERT INTO public.accounts (code, name, parent_id, account_type, normal_balance, is_header) VALUES 
('1100', 'Current Assets', (SELECT id FROM accounts WHERE code = '1000'), 'Asset', 'debit', true),
('2100', 'Current Liabilities', (SELECT id FROM accounts WHERE code = '2000'), 'Liability', 'credit', true),
('3100', 'Owner''s Equity', (SELECT id FROM accounts WHERE code = '3000'), 'Equity', 'credit', false),
('4100', 'Sales Revenue', (SELECT id FROM accounts WHERE code = '4000'), 'Revenue', 'credit', false),
('5100', 'Operating Expenses', (SELECT id FROM accounts WHERE code = '5000'), 'Expense', 'debit', true);

-- Level 3 Accounts
INSERT INTO public.accounts (code, name, parent_id, account_type, normal_balance, currency_code, is_header) VALUES 
('1110', 'Cash on Hand', (SELECT id FROM accounts WHERE code = '1100'), 'Asset', 'debit', 'IDR', false),
('1120', 'Bank Accounts', (SELECT id FROM accounts WHERE code = '1100'), 'Asset', 'debit', NULL, true),
('1200', 'Accounts Receivable', (SELECT id FROM accounts WHERE code = '1100'), 'Asset', 'debit', NULL, false),
('2110', 'Accounts Payable', (SELECT id FROM accounts WHERE code = '2100'), 'Liability', 'credit', NULL, false),
('2120', 'Taxes Payable', (SELECT id FROM accounts WHERE code = '2100'), 'Liability', 'credit', NULL, true),
('5110', 'Rent Expense', (SELECT id FROM accounts WHERE code = '5100'), 'Expense', 'debit', NULL, false),
('5120', 'Utilities Expense', (SELECT id FROM accounts WHERE code = '5100'), 'Expense', 'debit', NULL, false);

-- Level 4 Accounts
INSERT INTO public.accounts (code, name, parent_id, account_type, normal_balance, currency_code, is_header) VALUES 
('1121', 'Main Checking Account', (SELECT id FROM accounts WHERE code = '1120'), 'Asset', 'debit', 'IDR', false),
('1122', 'USD Savings Account', (SELECT id FROM accounts WHERE code = '1120'), 'Asset', 'debit', 'USD', false),
('2121', 'VAT Payable', (SELECT id FROM accounts WHERE code = '2120'), 'Liability', 'credit', NULL, false);
