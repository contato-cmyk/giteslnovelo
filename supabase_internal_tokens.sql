-- Create user_tokens table
create table user_tokens (
  user_id uuid references auth.users not null primary key,
  balance numeric default 0 not null,
  updated_at timestamp with time zone default now()
);

-- Function to handle new user token entry
create or replace function handle_new_user_tokens()
returns trigger as $$
begin
  insert into public.user_tokens (user_id, balance)
  values (new.id, 0);
  return new;
end;
$$ language plpgsql security definer;

-- Trigger to create a user_tokens entry for new users
create trigger on_auth_user_created_tokens
  after insert on auth.users
  for each row execute procedure public.handle_new_user_tokens();

-- Function to mint tokens
create or replace function mint_tokens(p_user_id uuid, p_amount numeric)
returns void as $$
begin
  update public.user_tokens
  set balance = balance + p_amount, updated_at = now()
  where user_id = p_user_id;
end;
$$ language plpgsql;

-- Function to burn tokens
create or replace function burn_tokens(p_user_id uuid, p_amount numeric)
returns void as $$
begin
  update public.user_tokens
  set balance = balance - p_amount, updated_at = now()
  where user_id = p_user_id;
end;
$$ language plpgsql;

-- Function to transfer tokens
create or replace function transfer_tokens(p_from_user_id uuid, p_to_user_id uuid, p_amount numeric)
returns void as $$
declare
  from_balance numeric;
begin
  -- Check sender's balance
  select balance into from_balance from public.user_tokens where user_id = p_from_user_id;

  if from_balance < p_amount then
    raise exception 'Saldo insuficiente para a transferência.';
  end if;

  -- Deduct from sender
  update public.user_tokens
  set balance = balance - p_amount, updated_at = now()
  where user_id = p_from_user_id;

  -- Add to receiver
  update public.user_tokens
  set balance = balance + p_amount, updated_at = now()
  where user_id = p_to_user_id;
end;
$$ language plpgsql;
