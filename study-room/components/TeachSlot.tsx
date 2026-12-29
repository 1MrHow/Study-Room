'use client';
import { useEffect, useState } from 'react';
import { supabase } from '@/lib/supabase';

export default function TeachSlot({ session }: { session: { id: string; starts_at: string } }) {
  const [open, setOpen] = useState(false);
  const [topic, setTopic] = useState('');
  const [message, setMessage] = useState('');

  useEffect(() => {
    const opensAt = new Date(session.starts_at).getTime() + 60 * 60 * 1000;
    const tick = () => setOpen(Date.now() >= opensAt);
    tick();
    const t = setInterval(tick, 15000);
    return () => clearInterval(t);
  }, [session.starts_at]);

  async function volunteer(e: React.FormEvent) {
    e.preventDefault();
    const { data: { user } } = await supabase.auth.getUser();
    const { error } = await supabase.from('lessons').insert({
      session_id: session.id, teacher_id: user!.id, topic,
      room_name: 'lesson-' + crypto.randomUUID(),
    });
    setMessage(error ? error.message : 'Thanks! Your lesson is announced.');
  }

  if (!open) return null;
  return (
    <form onSubmit={volunteer} className="border p-4 space-y-2">
      <h2 className="font-bold">Want to teach today?</h2>
      <input className="border p-2 w-full" placeholder="Your topic"
        value={topic} onChange={e => setTopic(e.target.value)} required />
      <button className="border p-2">Volunteer</button>
      <p>{message}</p>
    </form>
  );
}
