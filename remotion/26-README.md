# Remotion starter — intro / outro

Two animated cards, ready to render. Edit the text in `src/Root.tsx` (`defaultProps`),
or pass it on the command line.

```bash
cd remotion
npm install

# preview in the browser editor
npm run studio

# render
npm run render:intro     # -> remotion/out/intro.mp4
npm run render:outro     # -> remotion/out/outro.mp4

# one frame as a PNG (good for a thumbnail)
npm run still:intro
```

Arabic text uses Noto Naskh Arabic, which `../setup.sh` installs. If you write a
different font into the components, install it the same way so the glyphs stay joined.

Render settings live in `src/Root.tsx`: `durationInFrames`, `fps`, `width`, `height`.
Default is 1920x1080 at 30 fps, 5 s intro and 4 s outro.

لمعاينة الكروت: `npm run studio`. للتصدير: `npm run render:intro` و `npm run render:outro`.
غيّر الكلام من `src/Root.tsx` أو من سطر الأوامر.
