'use client';
import { useState } from 'react';
import { supabase } from '@/lib/supabase';

export default function Login() {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [signUp, setSignUp] = useState(false);
  const [error, setError] = useState('');

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    const creds = { email, password };
    const { data, error } = signUp
      ? await supabase.auth.signUp(creds)
      : await supabase.auth.signInWithPassword(creds);
    if (error) setError(error.message);
    else if (!data.session) setError('Check your email to confirm.');
    else window.location.href = '/session';
  }

  return (
    <form onSubmit={submit} className="max-w-sm mx-auto p-6 space-y-3">
      <h1 className="text-2xl font-bold">{signUp ? 'Sign up' : 'Log in'}</h1>
      <input className="border p-2 w-full" type="email" placeholder="Email"
        value={email} onChange={e => setEmail(e.target.value)} required />
      <input className="border p-2 w-full" type="password" placeholder="Password"
        value={password} onChange={e => setPassword(e.target.value)} required />
      {error && <p className="text-red-600">{error}</p>}
      <button className="border p-2 w-full font-bold">Continue</button>
      <button type="button" className="underline" onClick={() => setSignUp(!signUp)}>
        {signUp ? 'Have an account?' : 'Need an account?'}
      </button>
    </form>
  );
}
