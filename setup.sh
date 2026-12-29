set -e
cd /workspaces/Study-Room/study-room
mkdir -p lib components app/login app/session "app/room/[name]" app/api/token app/api/record

cat > lib/supabase.ts << 'EOF'
import { createBrowserClient } from '@supabase/ssr';
export const supabase = createBrowserClient(
  process.env.NEXT_PUBLIC_SUPABASE_URL!,
  process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!
);
EOF

cat > lib/server.ts << 'EOF'
import { createServerClient } from '@supabase/ssr';
import { cookies } from 'next/headers';
export async function serverClient() {
  const store = await cookies();
  return createServerClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!,
    { cookies: { getAll: () => store.getAll(), setAll: () => {} } }
  );
}
EOF

cat > app/page.tsx << 'EOF'
import { redirect } from 'next/navigation';
export default function Home() { redirect('/session'); }
EOF

cat > app/login/page.tsx << 'EOF'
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
EOF

cat > app/session/page.tsx << 'EOF'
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
EOF

cat > components/TeachSlot.tsx << 'EOF'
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
EOF

cat > components/LessonBoard.tsx << 'EOF'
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
EOF

cat > app/api/token/route.ts << 'EOF'
import { AccessToken } from 'livekit-server-sdk';
import { NextResponse } from 'next/server';
import { serverClient } from '@/lib/server';

export async function GET(req: Request) {
  const room = new URL(req.url).searchParams.get('room') ?? '';
  const supabase = await serverClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return NextResponse.json({ error: 'Please log in' }, { status: 401 });
  const { data: lesson } = await supabase.from('lessons')
    .select('teacher_id').eq('room_name', room).maybeSingle();
  if (!lesson) return NextResponse.json({ error: 'No such lesson' }, { status: 404 });

  const teacher = lesson.teacher_id === user.id;
  const at = new AccessToken(process.env.LIVEKIT_API_KEY!,
    process.env.LIVEKIT_API_SECRET!, { identity: user.id, ttl: '2h' });
  at.addGrant({ room, roomJoin: true, canPublish: teacher,
    canPublishData: true, canSubscribe: true });
  return NextResponse.json({ token: await at.toJwt(), teacher });
}
EOF

cat > app/api/record/route.ts << 'EOF'
import { EgressClient, EncodedFileOutput, S3Upload } from 'livekit-server-sdk';
import { NextResponse } from 'next/server';
import { serverClient } from '@/lib/server';

export async function POST(req: Request) {
  if (!process.env.S3_BUCKET) return NextResponse.json({ skipped: true });
  const { room } = await req.json();
  const supabase = await serverClient();
  const { data: { user } } = await supabase.auth.getUser();
  const { data: lesson } = await supabase.from('lessons')
    .select('teacher_id').eq('room_name', room).maybeSingle();
  if (!user || lesson?.teacher_id !== user.id)
    return NextResponse.json({ error: 'Not allowed' }, { status: 403 });

  const client = new EgressClient(process.env.LIVEKIT_URL!,
    process.env.LIVEKIT_API_KEY!, process.env.LIVEKIT_API_SECRET!);
  const active = await client.listEgress({ roomName: room, active: true });
  if (active.length) return NextResponse.json({ recording: true });

  const file = new EncodedFileOutput({
    filepath: 'lessons/' + room + '-{time}.mp4',
    output: { case: 's3', value: new S3Upload({
      accessKey: process.env.S3_KEY!, secret: process.env.S3_SECRET!,
      bucket: process.env.S3_BUCKET!, endpoint: process.env.S3_ENDPOINT!,
      region: 'auto', forcePathStyle: true,
    }) },
  });
  await client.startRoomCompositeEgress(room, { file }, { layout: 'speaker' });
  return NextResponse.json({ recording: true });
}
EOF

cat > "app/room/[name]/page.tsx" << 'EOF'
'use client';
import { useEffect, useState } from 'react';
import { useParams } from 'next/navigation';
import { LiveKitRoom, VideoConference } from '@livekit/components-react';
import '@livekit/components-styles';

export default function Room() {
  const { name } = useParams<{ name: string }>();
  const [info, setInfo] = useState<{ token?: string; teacher?: boolean; error?: string }>({});

  useEffect(() => {
    fetch('/api/token?room=' + name).then(r => r.json()).then(setInfo);
  }, [name]);

  if (!info.token) return <p className="p-6">{info.error ?? 'Joining...'}</p>;

  return (
    <LiveKitRoom serverUrl={process.env.NEXT_PUBLIC_LIVEKIT_URL} token={info.token}
      connect data-lk-theme="default" style={{ height: '100dvh' }}
      onConnected={() => { if (info.teacher) fetch('/api/record',
        { method: 'POST', body: JSON.stringify({ room: name }) }); }}>
      <VideoConference />
    </LiveKitRoom>
  );
}
EOF

echo "ALL FILES CREATED"