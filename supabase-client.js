import { createClient } from 'https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm';

// Public anon key: safe for browser use when Row Level Security policies are enabled.
// Never replace this with a service-role/secret key.
export const supabase = createClient(
  'https://hbjvxuxjpfhkqzpdoanr.supabase.co',
  'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImhianZ4dXhqcGZoa3F6cGRvYW5yIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTU5MTQyMzQsImV4cCI6MjExMTQ5MDIzNH0.B2D2wiLUeDqvhigwO15rVuCwW37eUCPaNzrX75D-TGQ'
);
