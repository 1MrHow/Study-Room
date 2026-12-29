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
