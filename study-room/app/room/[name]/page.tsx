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
