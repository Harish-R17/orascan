import * as dotenv from 'dotenv';
dotenv.config();

export class SeleniumConfig {
  /**
   * BASE_URL: The live deployed GitHub Pages URL.
   * Hardcoded localhost or dev servers are strictly prohibited.
   */
  public static get BASE_URL(): string {
    const url = process.env.BASE_URL || 'https://Harish-R17.github.io/orascan/';
    
    // Strict enforcement against local URLs
    if (url.includes('localhost') || url.includes('127.0.0.1') || url.includes('0.0.0.0')) {
      throw new Error(
        `[SECURITY & QUALITY GATE VIOLATION] Mandatory Requirement: Never run Selenium against localhost or dev servers. Found: ${url}. Selenium must execute against the LIVE GitHub Pages deployment.`
      );
    }
    return url.endsWith('/') ? url : `${url}/`;
  }

  public static readonly HEADLESS: boolean = process.env.HEADLESS !== 'false';
  public static readonly TIMEOUT_MS: number = parseInt(process.env.TIMEOUT_MS || '15000', 10);
  public static readonly IMPLICIT_WAIT_MS: number = parseInt(process.env.IMPLICIT_WAIT_MS || '5000', 10);
  public static readonly RETRY_ATTEMPTS: number = parseInt(process.env.RETRY_ATTEMPTS || '2', 10);
  public static readonly WINDOW_WIDTH: number = 1920;
  public static readonly WINDOW_HEIGHT: number = 1080;
  public static readonly RUN_ID: string = process.env.GITHUB_RUN_ID || `local_${Date.now()}`;
  public static readonly BROWSER: string = process.env.BROWSER || 'chrome';
}
