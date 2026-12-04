import React from 'react';
import {
  AbsoluteFill,
  interpolate,
  spring,
  useCurrentFrame,
  useVideoConfig,
} from 'remotion';

export type OutroProps = {
  title: string;
  subtitle: string;
};

export const Outro: React.FC<OutroProps> = ({title, subtitle}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const pop = spring({frame, fps, config: {damping: 16}});
  const fade = interpolate(frame, [0, 12], [0, 1], {
    extrapolateLeft: 'clamp',
    extrapolateRight: 'clamp',
  });

  return (
    <AbsoluteFill
      style={{
        background: 'linear-gradient(140deg, #03100c 0%, #0a2a20 60%, #05140f 100%)',
        justifyContent: 'center',
        alignItems: 'center',
        opacity: fade,
        fontFamily: '"Noto Naskh Arabic", "Noto Sans Arabic", sans-serif',
      }}
    >
      <div style={{transform: `scale(${pop})`, textAlign: 'center', direction: 'rtl'}}>
        <div style={{fontSize: 150, color: '#7de2b8'}}>{title}</div>
        <div
          style={{
            fontSize: 44,
            marginTop: 26,
            color: 'rgba(244,251,247,0.7)',
            direction: 'ltr',
            fontFamily: 'system-ui, sans-serif',
            letterSpacing: 3,
          }}
        >
          {subtitle}
        </div>
      </div>
    </AbsoluteFill>
  );
};
