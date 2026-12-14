export interface PresetDef {
  id: string;
  name: string;
  subtitle: string;
  glow: string;
  nightRed: boolean;
  clockStyle: string;
  swatch: string[];
}

export class PresetRegistry {
  static readonly PRESETS: PresetDef[] = [
    {
      id: 'liquid_air',
      name: '液态空气',
      subtitle: 'Liquid Air',
      glow: '#4DA3FF',
      nightRed: false,
      clockStyle: 'digital',
      swatch: ['#4DA3FF', '#8FD3FF', '#FFFFFF']
    },
    {
      id: 'crimson_night',
      name: '深红暗夜',
      subtitle: 'Crimson Night',
      glow: '#FF2A2A',
      nightRed: true,
      clockStyle: 'digital',
      swatch: ['#FF2A2A', '#8A1414', '#000000']
    },
    {
      id: 'flip_retro',
      name: '复古翻页',
      subtitle: 'Flip Retro',
      glow: '#FFB45C',
      nightRed: false,
      clockStyle: 'flip',
      swatch: ['#FFB45C', '#FF7A3C', '#2B1A0E']
    },
    {
      id: 'vinyl_glow',
      name: '黑胶霓虹',
      subtitle: 'Vinyl Glow',
      glow: '#C86BFF',
      nightRed: false,
      clockStyle: 'digital',
      swatch: ['#C86BFF', '#FF6BD6', '#1A0E2B']
    },
    {
      id: 'oled_zero',
      name: '极简 OLED',
      subtitle: 'OLED Zero',
      glow: '#7CFFB2',
      nightRed: false,
      clockStyle: 'oled',
      swatch: ['#7CFFB2', '#2E5C45', '#000000']
    }
  ];

  static get(id: string): PresetDef {
    for (let i = 0; i < PresetRegistry.PRESETS.length; i++) {
      if (PresetRegistry.PRESETS[i].id === id) {
        return PresetRegistry.PRESETS[i];
      }
    }
    return PresetRegistry.PRESETS[0];
  }
}
