import React from 'react';
import {Composition} from 'remotion';
import {Intro} from './Intro';
import {Outro} from './Outro';

export const RemotionRoot: React.FC = () => {
  return (
    <>
      <Composition
        id="Intro"
        component={Intro}
        durationInFrames={150}
        fps={30}
        width={1920}
        height={1080}
        defaultProps={{
          title: 'أدوات الفيديو',
          subtitle: 'Video Toolkit',
          note: 'قص · دمج · ضغط · ترجمة · مونتاج',
        }}
      />
      <Composition
        id="Outro"
        component={Outro}
        durationInFrames={120}
        fps={30}
        width={1920}
        height={1080}
        defaultProps={{
          title: 'تم',
          subtitle: 'ffmpeg + Remotion',
        }}
      />
    </>
  );
};
