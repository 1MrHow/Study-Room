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
