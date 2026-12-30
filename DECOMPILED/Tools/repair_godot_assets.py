from pathlib import Path
from typing import Any
import shutil


def repair_ogg(path: Path, output: Path):
    data = path.read_bytes()
    if data[:4] == b'OggS':
        print(f'Already valid Ogg file: {path}')
        return
    if data[:3] == b'ggS':
        repaired = b'O' + data
        output.write_bytes(repaired)
        print(f'Repaired Ogg header and wrote: {output}')
        return
    print(f'Unable to repair audio header. Found: {data[:8]}')


def convert_gif_to_mp4(gif_path: Path, output: Path, fps: int = 12):
    try:
        from PIL import Image, ImageSequence
    except ImportError:
        print('Install pillow: pip install pillow')
        return
    try:
        import imageio
    except ImportError:
        print('Install imageio and imageio-ffmpeg: pip install imageio imageio-ffmpeg')
        return

    with Image.open(gif_path) as im:
        durations = []
        frames = []
        for frame in ImageSequence.Iterator(im):
            frame_rgb = frame.convert('RGB')
            frames.append(frame_rgb)
            durations.append(frame.info.get('duration', 100))

        if durations:
            avg_duration = sum(durations) / len(durations)
            if avg_duration > 0:
                fps = int(1000.0 / avg_duration)
                fps = max(1, min(fps, 30))

        try:
            import numpy as np
        except ImportError:
            print('Install numpy: pip install numpy')
            return

        try:
            writer: Any = imageio.get_writer(str(output), format='FFMPEG', fps=fps, codec='libx264', quality=8, macro_block_size=2)
            with writer as w:
                for frame in frames:
                    w.append_data(np.asarray(frame))
            print(f'Converted GIF to MP4: {output}')
            return
        except Exception as e:
            print('Failed to create FFMPEG writer with imageio:', e)
            print('Falling back to ffmpeg command-line if available.')

        try:
            import subprocess
            ffmpeg = shutil.which('ffmpeg')
            if not ffmpeg:
                raise FileNotFoundError('ffmpeg not found')
            subprocess.run([
                ffmpeg,
                '-y',
                '-i',
                str(gif_path),
                '-vf',
                'scale=trunc(iw/2)*2:trunc(ih/2)*2',
                '-movflags',
                '+faststart',
                '-pix_fmt',
                'yuv420p',
                str(output),
            ], check=True)
            print(f'Converted GIF to MP4 with ffmpeg: {output}')
            return
        except Exception as e:
            print('FFMPEG fallback failed:', e)
            print('Install imageio-ffmpeg or ensure ffmpeg is available.')
            return


def fix_video_artifacts(input_path: Path, output_path: Path):
    import subprocess
    ffmpeg = shutil.which('ffmpeg')
    if not ffmpeg:
        print('ffmpeg not found, cannot re-encode the video.')
        return

    print(f'Re-encoding {input_path.name} to WebM (VP8) to fix Godot playback artifacts...')
    try:
        subprocess.run([
            ffmpeg,
            '-y',
            '-i', str(input_path),
            '-c:v', 'libvpx',       # Native VP8 software decoding avoids OS codec glitches
            '-crf', '10',           # High quality
            '-b:v', '2M',           # Target bitrate
            '-c:a', 'libvorbis',    # Vorbis audio natively supported
            str(output_path),
        ], check=True)
        print(f'Successfully created artifact-free video: {output_path}')
    except Exception as e:
        print('Failed to re-encode the video:', e)


def main():
    base = Path(__file__).resolve().parent.parent
    slam_path = base / 'Audio' / 'SoundEffect' / 'slam.ogg'
    fixed_slam = base / 'Audio' / 'SoundEffect' / 'slam_fixed.ogg'
    gif_path = base / 'fire-102.gif'
    mp4_path = base / 'fire-102.mp4'
    
    # Auto-detect the intro video even if it's inside a subfolder
    intro_path = base / 'intro.mp4'
    if not intro_path.exists():
        found_intros = list(base.rglob('*intro*.mp4'))
        if found_intros:
            intro_path = found_intros[0]
            
    fixed_intro_path = base / 'intro_fixed.webm'

    if slam_path.exists():
        repair_ogg(slam_path, fixed_slam)
    else:
        print(f'Missing file: {slam_path}')

    if gif_path.exists():
        convert_gif_to_mp4(gif_path, mp4_path)
    else:
        print(f'Missing file: {gif_path}')

    if intro_path.exists():
        fix_video_artifacts(intro_path, fixed_intro_path)
    else:
        print(f'Missing file: Could not find any intro video in {base}')

    print('\nAfter running this script:')
    print('- Replace the title menu sound path with slam_fixed.ogg if the original is still invalid.')
    print('- Ensure fire-102.mp4 exists before opening the menu scene.')
    print('- Update your intro VideoStreamPlayer to use intro_fixed.webm instead of the original video.')


if __name__ == '__main__':
    main()
