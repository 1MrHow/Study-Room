'use client';
import { useEffect, useState } from 'react';
import { supabase } from '@/lib/supabase';
import TeachSlot from '@/components/TeachSlot';
import LessonBoard from '@/components/LessonBoard';

type Session = { id: string; starts_at: string; ends_at: string };

export default function SessionPage() {
  const [session, setSession] = useState<Session | null>(null);
  const [subject, setSubject] = useState('');
  const [minutes, setMinutes] = useState(60);
  const [goals, setGoals] = useState('');
  const [done, setDone] = useState(false);
  const [error, setError] = useState('');

  useEffect(() => {
    (async () => {
      const { data: { user } } = await supabase.auth.getUser();
      if (!user) { window.location.href = '/login'; return; }
      const now = new Date().toISOString();
      const { data } = await supabase.from('sessions').select('*')
        .lte('starts_at', now).gte('ends_at', now).limit(1);
      setSession(data?.[0] ?? null);
    })();
  }, []);

  async function checkIn(e: React.FormEvent) {
    e.preventDefault();
    const { data: { user } } = await supabase.auth.getUser();
    const { error } = await supabase.from('checkins').upsert(
      { session_id: session!.id, user_id: user!.id, subject, minutes, goals },
      { onConflict: 'session_id,user_id' });
    if (error) setError(error.message); else setDone(true);
  }

  if (!session) return <p className="p-6">No session is open right now.</p>;
  if (done) return (
    <div className="max-w-md mx-auto p-6 space-y-4">
      <p>You&apos;re in. Happy studying!</p>
      <TeachSlot session={session} />
      <LessonBoard session={session} />
    </div>
  );

  return (
    <form onSubmit={checkIn} className="max-w-md mx-auto p-6 space-y-3">
      <h1 className="text-2xl font-bold">What are you studying today?</h1>
      <input className="border p-2 w-full" placeholder="Subject"
        value={subject} onChange={e => setSubject(e.target.value)} required />
      <input className="border p-2 w-full" type="number" min={5} max={120}
        value={minutes} onChange={e => setMinutes(+e.target.value)} />
      <textarea className="border p-2 w-full" placeholder="Your goals"
        value={goals} onChange={e => setGoals(e.target.value)} required />
      {error && <p className="text-red-600">{error}</p>}
      <button className="border p-2 w-full font-bold">Start studying</button>
    </form>
  );
}
