-----
name: PharmaFlow Enterprise
colors:
  surface: '#faf8ff'
  surface-dim: '#d8d9e6'
  surface-bright: '#faf8ff'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#f2f3ff'
  surface-container: '#ecedfa'
  surface-container-high: '#e7e7f4'
  surface-container-highest: '#e1e2ee'
  on-surface: '#191b24'
  on-surface-variant: '#424656'
  inverse-surface: '#2e303a'
  inverse-on-surface: '#eff0fd'
  outline: '#737687'
  outline-variant: '#c2c6d9'
  surface-tint: '#0053da'
  primary: '#004cca'
  on-primary: '#ffffff'
  primary-container: '#0062ff'
  on-primary-container: '#f3f3ff'
  inverse-primary: '#b4c5ff'
  secondary: '#006c49'
  on-secondary: '#ffffff'
  secondary-container: '#6cf8bb'
  on-secondary-container: '#00714d'
  tertiary: '#9e3100'
  on-tertiary: '#ffffff'
  tertiary-container: '#c84000'
  on-tertiary-container: '#fff1ed'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#dbe1ff'
  primary-fixed-dim: '#b4c5ff'
  on-primary-fixed: '#00174b'
  on-primary-fixed-variant: '#003ea8'
  secondary-fixed: '#6ffbbe'
  secondary-fixed-dim: '#4edea3'
  on-secondary-fixed: '#002113'
  on-secondary-fixed-variant: '#005236'
  tertiary-fixed: '#ffdbcf'
  tertiary-fixed-dim: '#ffb59c'
  on-tertiary-fixed: '#390c00'
  on-tertiary-fixed-variant: '#832700'
  background: '#faf8ff'
  on-background: '#191b24'
  surface-variant: '#e1e2ee'
typography:
  display-lg:
    fontFamily: Inter
    fontSize: 32px
    fontWeight: '700'
    lineHeight: 40px
    letterSpacing: -0.02em
  display-lg-mobile:
    fontFamily: Inter
    fontSize: 28px
    fontWeight: '700'
    lineHeight: 36px
    letterSpacing: -0.01em
  headline-md:
    fontFamily: Inter
    fontSize: 24px
    fontWeight: '600'
    lineHeight: 32px
    letterSpacing: -0.01em
  title-lg:
    fontFamily: Inter
    fontSize: 20px
    fontWeight: '600'
    lineHeight: 28px
  body-md:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 24px
  body-sm:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 20px
  label-md:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: '600'
    lineHeight: 16px
  mono-data:
    fontFamily: Geist
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 20px
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  unit: 4px
  xs: 4px
  sm: 8px
  md: 16px
  lg: 24px
  xl: 32px
  gutter: 16px
  margin-mobile: 16px
  margin-tablet: 32px
---

## Brand & Style
The design system is engineered for high-stakes pharmaceutical environments where clarity, speed of cognition, and institutional trust are paramount. The aesthetic is **Corporate Modern with a Minimalist execution**, drawing inspiration from high-performance productivity tools. 

The interface prioritizes utility without sacrificing a premium feel. It employs expansive white space (or deep slate in dark mode), precise geometry, and a systematic approach to information density. The goal is to reduce cognitive load for pharmacists and supply chain managers by using a \"content-first\" hierarchy where the UI recedes to highlight critical data and life-saving workflows.

## Colors
The color palette is rooted in a functional \"Signal & Surface\" strategy. 

- **Primary Blue (#0062FF)**: Reserved for primary actions, brand presence, and active selection states.
- **Secondary Emerald (#10B981)**: Used sparingly for secondary progression or pharmaceutical-specific \"verified\" states.
- **Neutral Scale**: Uses a sophisticated range of grays to define boundaries. In Light Mode, the background is a clean `#F9FAFB`. In Dark Mode, the system shifts to a deep charcoal `#0B0E14` to maintain high contrast with medical data.
- **Semantic Colors**: Standardized across the platform for immediate recognition: Success (Green), Warning (Orange), Error (Red), and Info (Blue).

## Typography
This design system utilizes **Inter** as its primary typeface due to its exceptional legibility in data-heavy enterprise contexts. 

- **Hierarchy**: Large, bold titles provide clear entry points for pages, while smaller, semi-bold labels are used for form fields and table headers to maximize screen real estate.
- **Numerical Data**: For SKU numbers, batch IDs, and dosages, use the `mono-data` style (leveraging a monospaced font like Geist) to ensure character alignment and prevent visual \"jitter\" when numbers change.
- **Mobile Adaptivity**: Display sizes scale down by approximately 15% on mobile devices to prevent excessive line-wrapping while maintaining the \"Large Title\" aesthetic.

## Layout & Spacing
The layout follows a strict **4px baseline grid** to ensure mathematical harmony across all components.

- **Grid System**: Use a fluid 4-column grid for mobile and an 8-column grid for tablets.
- **Touch Targets**: All interactive elements must maintain a minimum hit area of 44x44px, regardless of the visual size of the icon or label.
- **Safe Zones**: Adhere strictly to iOS/Android safe area insets for bottom sheets and navigation bars to ensure accessibility across bezel-less displays.

## Elevation & Depth
The system uses **Tonal Layering** combined with **Ambient Shadows** to communicate hierarchy.

- **Level 0 (Base)**: `#F9FAFB` (Light) / `#0B0E14` (Dark). Used for the main canvas.
- **Level 1 (Cards)**: White (Light) / `#161B22` (Dark). Features a 1px subtle stroke (`#E5E7EB`) and a very soft shadow (Y: 2px, Blur: 4px, Opacity: 4%).
- **Level 2 (Modals/Bottom Sheets)**: Features a more pronounced shadow (Y: 8px, Blur: 16px, Opacity: 8%) to indicate it is an actionable layer sitting above the main content.
- **Dark Mode Depth**: Instead of shadows, use subtle \"inner glows\" (1px top border at 10% opacity) to define edges of containers.

## Shapes
The design system adopts a **Rounded** shape language to soften the industrial nature of pharmaceutical software.

- **Base Radius**: 8px for standard components like input fields and buttons.
- **Container Radius**: 12px for cards and internal dashboard modules.
- **Large Container Radius**: 16px for primary page containers and bottom sheets.
- **Full Radius**: Reserved for status badges (pills) and floating action buttons (FABs).

## Components
- **Buttons**: Primary buttons use the `#0062FF` fill with white text. Secondary buttons use a subtle gray ghost style with a 1px border. All buttons have a height of 48px for mobile accessibility.
- **Cards**: Cards are the primary vessel for data. They should include a 16px internal padding and use `title-lg` for headers.
- **Data Tables**: Designed for mobile \"List-View\" cards. Key metrics (e.g., Inventory Count) should be right-aligned; labels should be left-aligned.
- **Input Fields**: Must include a clear focus state (2px Primary Blue border). Error states must include both a red border and a helper icon for accessibility.
- **Bottom Sheets**: The primary mobile pattern for complex filters or batch actions. Includes a 4px \"grabber\" handle at the top.
- **Status Indicators**: Use \"Pill\" shapes with low-opacity backgrounds (e.g., Error: 10% Red background, 100% Red text) for high legibility without overwhelming the layout.
- **Navigation**: Use a persistent bottom navigation bar for primary modules (Dashboard, Inventory, Orders, Settings) with 24px line icons.
