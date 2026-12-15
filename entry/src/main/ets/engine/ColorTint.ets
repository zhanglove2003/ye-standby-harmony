/**
 * ArkUI hex colors are #AARRGGBB: the alpha pair comes FIRST.
 * Appending an alpha suffix to '#RRGGBB' silently yields a different hue
 * ('#4DA3FF' + '33' -> '#4DA3FF33' = alpha 4D, rgb A3FF33, a lime green),
 * so every translucent tint is built here instead of by string concatenation.
 */
export class ColorTint {
  static withAlpha(hex: string, alpha: string): string {
    if (hex.length !== 7 || hex.charAt(0) !== '#') {
      throw new Error(`ColorTint.withAlpha expects #RRGGBB, got '${hex}'`);
    }
    if (alpha.length !== 2) {
      throw new Error(`ColorTint.withAlpha expects a 2-digit alpha, got '${alpha}'`);
    }
    return '#'.concat(alpha, hex.substring(1));
  }
}
