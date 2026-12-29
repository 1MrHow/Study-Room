'use client';
import { useEffect, useState } from 'react';
import { supabase } from '@/lib/supabase';

type Lesson = { id: string; topic: string; room_name: string };

export default function LessonBoard({ session }: { session: { id: string; ends_at: string } }) {
  const [lessons, setLessons] = useState<Lesson[]>([]);
  const [live, setLive] = useState(false);
  const [toast, setToast] = useState('');

  useEffect(() => {
    const load = () => supabase.from('lessons').select('*').eq('session_id', session.id)
      .then(({ data }) => setLessons(data ?? []));
    load();
    const channel = supabase.channel('lessons-' + session.id)
      .on('postgres_changes',
        { event: 'INSERT', schema: 'public', table: 'lessons',
          filter: 'session_id=eq.' + session.id },
        payload => { setToast('New lesson: ' + payload.new.topic); load(); })
      .subscribe();
    return () => { supabase.removeChannel(channel); };
  }, [session.id]);

  useEffect(() => {
    const goLive = new Date(session.ends_at).getTime() - 30 * 60 * 1000;
    const tick = () => setLive(Date.now() >= goLive);
    tick();
    const t = setInterval(tick, 5000);
    return () => clearInterval(t);
  }, [session.ends_at]);

  return (
    <div className="space-y-2">
      {live && <p className="border p-3 font-bold">Live lessons are open. Join one or keep studying.</p>}
      {toast && <p className="border p-3" onClick={() => setToast('')}>{toast}</p>}
      <h2 className="font-bold">Today&apos;s lessons</h2>
      {lessons.map(l => (
        <div key={l.id} className="border p-3 flex justify-between gap-2">
          <span>{l.topic}</span>
          {live
            ? <a className="underline" href={'/room/' + l.room_name} target="_blank">Join live</a>
            : <span>Opens later</span>}
        </div>
      ))}
    </div>
  );
}
