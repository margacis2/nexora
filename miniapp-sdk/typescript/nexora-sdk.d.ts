export interface NexoraAppInfo {
  id: string;
  name: string;
  version: string;
  developer: string;
  type: 'web' | 'static' | 'native' | 'webapp' | 'external';
  hostVersion: string;
  offline: boolean;
  network: boolean;
  grantedPermissions: string[];
}

export interface NexoraThemeInfo {
  brightness: 'light' | 'dark';
  primaryColor: string;
  surfaceColor: string;
  backgroundColor: string;
  onSurfaceColor: string;
}

export interface NexoraFilePickOptions {
  allowedExtensions?: string[];
  readTextPreview?: boolean;
}

export interface NexoraPickedFile {
  name: string;
  sizeBytes: number;
  extension?: string;
  textContent?: string;
}

export interface NexoraSharePayload {
  title?: string;
  text: string;
}

export interface NexoraNotificationPayload {
  title: string;
  body: string;
}

export interface NexoraSdk {
  readonly sdkVersion: string;
  readonly app: {
    getInfo(): Promise<NexoraAppInfo>;
  };
  readonly storage: {
    get(key: string): Promise<string | null>;
    set(key: string, value: string | unknown): Promise<boolean>;
    remove(key: string): Promise<boolean>;
    keys(): Promise<string[]>;
  };
  readonly navigation: {
    open(target: string): Promise<boolean>;
    close(): Promise<boolean>;
  };
  readonly files: {
    pick(options?: NexoraFilePickOptions): Promise<NexoraPickedFile | null>;
  };
  readonly share: {
    open(payload: NexoraSharePayload): Promise<boolean>;
  };
  readonly clipboard: {
    read(): Promise<string>;
    write(text: string): Promise<boolean>;
  };
  readonly theme: {
    get(): Promise<NexoraThemeInfo>;
  };
  readonly notifications: {
    request(payload: NexoraNotificationPayload): Promise<boolean>;
  };
}

declare global {
  interface Window {
    Nexora: NexoraSdk;
  }
}

export {};
