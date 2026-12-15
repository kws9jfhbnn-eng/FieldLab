$ErrorActionPreference = 'Stop'

$target = Join-Path (Get-Location) 'src\components\LanguageSwitcher.tsx'

if (-not (Test-Path (Split-Path $target -Parent))) {
  throw "src/components folder not found. Run this script from inside fieldlab-website."
}

$code = @'
'use client'

import { useEffect, useRef, useState } from 'react'

type Language = 'ar' | 'en'

declare global {
  interface Window {
    google?: {
      translate?: {
        TranslateElement?: new (
          options: Record<string, unknown>,
          elementId: string
        ) => unknown
      }
    }
    fieldLabGoogleTranslateInit?: () => void
  }
}

function setGoogleTranslateCookie(language: Language) {
  const expired = 'expires=Thu, 01 Jan 1970 00:00:00 GMT'

  if (language === 'en') {
    document.cookie = 'googtrans=/ar/en; path=/'
    return
  }

  document.cookie = `googtrans=; ${expired}; path=/`
}

export default function LanguageSwitcher() {
  const [language, setLanguage] = useState<Language>('ar')
  const [open, setOpen] = useState(false)
  const menuRef = useRef<HTMLDivElement>(null)

  useEffect(() => {
    const saved =
      (localStorage.getItem('fieldlab-language') as Language) || 'ar'

    setLanguage(saved)
    document.documentElement.lang = saved
    document.documentElement.dir = saved === 'ar' ? 'rtl' : 'ltr'

    if (saved === 'en') {
      document.querySelectorAll<HTMLElement>('[dir="rtl"]').forEach((element) => {
        element.dir = 'ltr'
      })
    }

    const mountId = 'fieldlab-google-translate'

    const initialize = () => {
      if (!window.google?.translate?.TranslateElement) return
      if (document.querySelector('.goog-te-combo')) return

      new window.google.translate.TranslateElement(
        {
          pageLanguage: 'ar',
          includedLanguages: 'en',
          autoDisplay: false,
        },
        mountId
      )
    }

    window.fieldLabGoogleTranslateInit = initialize

    if (window.google?.translate?.TranslateElement) {
      initialize()
    } else if (!document.getElementById('fieldlab-google-translate-script')) {
      const script = document.createElement('script')
      script.id = 'fieldlab-google-translate-script'
      script.src =
        'https://translate.google.com/translate_a/element.js?cb=fieldLabGoogleTranslateInit'
      script.async = true
      document.head.appendChild(script)
    }

    function closeOnOutsideClick(event: MouseEvent) {
      if (!menuRef.current?.contains(event.target as Node)) {
        setOpen(false)
      }
    }

    document.addEventListener('mousedown', closeOnOutsideClick)

    return () => {
      document.removeEventListener('mousedown', closeOnOutsideClick)
    }
  }, [])

  function changeLanguage(nextLanguage: Language) {
    if (nextLanguage === language) {
      setOpen(false)
      return
    }

    localStorage.setItem('fieldlab-language', nextLanguage)
    setGoogleTranslateCookie(nextLanguage)
    document.documentElement.lang = nextLanguage
    document.documentElement.dir =
      nextLanguage === 'ar' ? 'rtl' : 'ltr'
    setLanguage(nextLanguage)
    setOpen(false)
    window.location.reload()
  }

  return (
    <>
      <style jsx global>{`
        .goog-te-banner-frame.skiptranslate,
        .goog-te-balloon-frame,
        #goog-gt-tt,
        .goog-tooltip,
        .goog-tooltip:hover {
          display: none !important;
        }

        body {
          top: 0 !important;
        }

        .goog-text-highlight {
          background-color: transparent !important;
          box-shadow: none !important;
        }
      `}</style>

      <div
        id="fieldlab-google-translate"
        className="hidden"
        aria-hidden="true"
      />

      <div ref={menuRef} className="relative">
        <button
          type="button"
          onClick={() => setOpen((value) => !value)}
          aria-label="Change language"
          aria-expanded={open}
          className="flex h-12 w-12 items-center justify-center rounded-2xl border border-slate-200 bg-white text-slate-700 shadow-sm transition hover:border-blue-300 hover:bg-blue-50 hover:text-blue-600"
        >
          <svg
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            strokeWidth="2"
            strokeLinecap="round"
            strokeLinejoin="round"
            className="h-6 w-6"
            aria-hidden="true"
          >
            <circle cx="12" cy="12" r="9" />
            <path d="M3 12h18" />
            <path d="M12 3a14 14 0 0 1 0 18" />
            <path d="M12 3a14 14 0 0 0 0 18" />
          </svg>
        </button>

        {open && (
          <div className="absolute left-0 top-14 z-[100] min-w-36 overflow-hidden rounded-2xl border border-slate-200 bg-white p-1 shadow-xl">
            <button
              type="button"
              onClick={() => changeLanguage('ar')}
              className={`flex w-full items-center justify-between rounded-xl px-4 py-3 text-sm font-black transition ${
                language === 'ar'
                  ? 'bg-blue-600 text-white'
                  : 'text-slate-700 hover:bg-slate-100'
              }`}
            >
              <span>العربية</span>
              <span>AR</span>
            </button>

            <button
              type="button"
              onClick={() => changeLanguage('en')}
              className={`flex w-full items-center justify-between rounded-xl px-4 py-3 text-sm font-black transition ${
                language === 'en'
                  ? 'bg-blue-600 text-white'
                  : 'text-slate-700 hover:bg-slate-100'
              }`}
            >
              <span>English</span>
              <span>EN</span>
            </button>
          </div>
        )}
      </div>
    </>
  )
}

'@

[System.IO.File]::WriteAllText(
  $target,
  $code,
  [System.Text.UTF8Encoding]::new($false)
)

Write-Host ''
Write-Host 'Language button has been fixed.' -ForegroundColor Green
Write-Host 'The button now uses Google Translate for the page content.' -ForegroundColor Green
Write-Host ''

Write-Host 'Checking TypeScript...' -ForegroundColor Cyan
npx tsc --noEmit

if ($LASTEXITCODE -eq 0) {
  Write-Host ''
  Write-Host 'TypeScript completed without errors.' -ForegroundColor Green
  Write-Host 'Run the website, open the globe button, then choose English.' -ForegroundColor Green
} else {
  exit $LASTEXITCODE
}
