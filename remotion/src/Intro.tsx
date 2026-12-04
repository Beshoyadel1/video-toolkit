import React from 'react';
import {
  AbsoluteFill,
  interpolate,
  spring,
  useCurrentFrame,
  useVideoConfig,
} from 'remotion';

export type IntroProps = {
  title: string;
  subtitle: string;
  note: string;
};

const ARABIC_FONT = '"Noto Naskh Arabic", "Noto Sans Arabic", sans-serif';

export const Intro: React.FC<IntroProps> = ({title, subtitle, note}) => {
  const frame = useCurrentFrame();
  const {fps, durationInFrames} = useVideoConfig();

  const pop = spring({frame, fps, config: {damping: 14, mass: 0.7}});
  const lineWidth = interpolate(frame, [10, 45], [0, 620], {
    extrapolateLeft: 'clamp',
    extrapolateRight: 'clamp',
  });
  const subtitleOpacity = interpolate(frame, [30, 55], [0, 1], {
    extrapolateLeft: 'clamp',
    extrapolateRight: 'clamp',
  });
  const noteOpacity = interpolate(frame, [60, 85], [0, 1], {
    extrapolateLeft: 'clamp',
    extrapolateRight: 'clamp',
  });
  const fadeOut = interpolate(
    frame,
    [durationInFrames - 20, durationInFrames - 1],
    [1, 0],
    {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'}
  );

  return (
    <AbsoluteFill
      style={{
        background: 'linear-gradient(140deg, #05140f 0%, #0a2a20 55%, #03100c 100%)',
        opacity: fadeOut,
        justifyContent: 'center',
        alignItems: 'center',
        fontFamily: ARABIC_FONT,
      }}
    >
      <div
        style={{
          position: 'absolute',
          width: 900,
          height: 900,
          borderRadius: '50%',
          background: 'radial-gradient(circle, rgba(20,190,120,0.16) 0%, rgba(0,0,0,0) 70%)',
          transform: `scale(${pop})`,
        }}
      />
      <div
        style={{
          transform: `scale(${0.85 + pop * 0.15})`,
          opacity: pop,
          textAlign: 'center',
          direction: 'rtl',
        }}
      >
        <div style={{fontSize: 130, color: '#f4fbf7', lineHeight: 1.15}}>{title}</div>
        <div
          style={{
            height: 6,
            width: lineWidth,
            margin: '28px auto 26px auto',
            borderRadius: 3,
            background: 'linear-gradient(90deg, #17c07c, #7de2b8)',
          }}
        />
        <div
          style={{
            fontSize: 54,
            letterSpacing: 6,
            color: '#8fe3c1',
            opacity: subtitleOpacity,
            direction: 'ltr',
            fontFamily: 'system-ui, sans-serif',
          }}
        >
          {subtitle}
        </div>
        <div
          style={{
            fontSize: 38,
            marginTop: 34,
            color: 'rgba(244,251,247,0.72)',
            opacity: noteOpacity,
          }}
        >
          {note}
        </div>
      </div>
    </AbsoluteFill>
  );
};
