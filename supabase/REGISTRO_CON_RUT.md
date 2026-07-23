# Registro con RUT — Diseño Técnico

## Objetivo
Impedir que una misma persona (mismo RUT) cree múltiples cuentas en Cotizapp.

---

## Cambio en el Esquema

`profiles.rut` ahora es:

```sql
rut text not null unique
```

- **NOT NULL**: obligatorio en el registro
- **UNIQUE**: a nivel global, no por usuario. Si el RUT `12.345.678-9` ya está en `profiles`, nadie más puede usarlo.

---

## Flujo de Registro (Cliente)

```
┌─────────────────────────────────────────────────────────────┐
│  RegisterScreen                                             │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────┐ │
│  │   Email     │  │  Password   │  │  Confirm Password   │ │
│  └─────────────┘  └─────────────┘  └─────────────────────┘ │
│  ┌─────────────────────────────────────────────────────────┐│
│  │   RUT (obligatorio, validado con formato chileno)       ││
│  └─────────────────────────────────────────────────────────┘│
│  ┌─────────────────────────────────────────────────────────┐│
│  │   Nombre / Razón Social (para el perfil de empresa)     ││
│  └─────────────────────────────────────────────────────────┘│
└─────────────────────────────────────────────────────────────┘
```

### Pasos

1. **Validación local**
   - Email válido
   - Password ≥ 6 caracteres (o la regla que usemos)
   - Password == Confirm Password
   - **RUT válido** (formato chileno: `12.345.678-9` o `12345678-9`)
   - **Nombre/Razón Social no vacío**

2. **Verificar RUT disponible (RPC)**
   ```dart
   final isAvailable = await supabase
       .rpc('is_rut_available', params: {'p_rut': rut});
   ```
   - Si `false` → mostrar error: *"Este RUT ya está registrado"*
   - Si `true` → continuar

3. **Crear usuario en Auth**
   ```dart
   final authResponse = await supabase.auth.signUp(
     email: email,
     password: password,
   );
   ```

4. **Insertar perfil**
   ```dart
   await supabase.from('profiles').insert({
     'user_id': authResponse.user!.id,
     'name': businessName,
     'rut': rut,
     'address': '',      // Se completa después en ProfileScreen
     'phone': '',
   });
   ```
   - Si falla por `unique` constraint (race condition) → ir al paso 5

5. **Rollback en caso de fallo**
   Si el perfil no se pudo insertar (RUT duplicado por race condition), el usuario de `auth.users` queda "huérfano". Para limpiarlo:

   ```dart
   // Llamar a la función SQL de limpieza
   await supabase.rpc('delete_orphan_user_by_email', params: {
     'p_email': email,
   });
   ```
   > **Nota**: `delete_orphan_user_by_email` solo borra si no existe fila en `profiles` para ese `auth.users.id`. Requiere privilegios `SECURITY DEFINER`.

6. **Redirección**
   - Si todo OK → navegar a `/home` o a `ProfileScreen` para completar datos.

---

## Edge Case: Usuario huérfano

### Causa
Entre el paso 2 (verificación) y el paso 4 (inserción), otro usuario registró el mismo RUT. El `UNIQUE` constraint de PostgreSQL rechaza la inserción del perfil.

### Estado
- `auth.users` → tiene al usuario
- `public.profiles` → NO tiene al usuario
- El usuario no puede loguearse funcionalmente (la app requiere perfil para operar)

### Solución
La función `delete_orphan_user_by_email` lo elimina de `auth.users` automáticamente, permitiendo que el usuario reintente el registro.

---

## Cambios Necesarios en la App

### 1. `RegisterScreen`
- Agregar campo `RUT` (obligatorio)
- Agregar campo `Nombre / Razón Social` (obligatorio)
- Llamar a `is_rut_available` antes de `signUp`
- Enviar `name` y `rut` al `AuthService`

### 2. `AuthService.register()`
- Firma actual: `register(String email, String password)`
- Nueva firma: `register(String email, String password, String rut, String businessName)`
- Implementar el flujo de 5 pasos descrito arriba

### 3. Validador de RUT
- Reutilizar el existente en `lib/src/utils/validators.dart`
- Asegurar que formatee a `XX.XXX.XXX-X` antes de enviar a la DB

### 4. GoRouter / SplashScreen
- El `SplashScreen` actual redirige a `/home` si `authStateChanges` tiene usuario.
- **Nueva validación**: verificar que exista fila en `profiles`. Si no existe, redirigir a `/complete-profile` en vez de `/home`.

---

## Consideraciones de Seguridad

| Riesgo | Mitigación |
|--------|-----------|
| **Race condition** | `UNIQUE` constraint en PostgreSQL + función de limpieza de huérfanos |
| **Fuerza bruta en RUT** | `is_rut_available` es una RPC pública. No hay rate-limit nativo en Supabase. Se puede agregar un delay artificial en el cliente o usar una Edge Function con rate limiting. |
| **RUT falso** | Validación de formato en cliente + validación de dígito verificador. No garantiza que el RUT exista en el SII, pero bloquea el 99% de los errores. |
| **Borrado de cuenta ajena** | `delete_orphan_user_by_email` solo borra si NO existe perfil. No puede borrar usuarios activos. |

---

## Alternativa: Edge Function

Si el flujo de 5 pasos en el cliente parece frágil, la alternativa robusta es una **Supabase Edge Function**:

```typescript
// supabase/functions/register-with-rut/index.ts
Deno.serve(async (req) => {
  const { email, password, rut, name } = await req.json();

  // 1. Verificar RUT
  const { data: existing } = await supabase.from('profiles')
    .select('id').eq('rut', rut).single();
  if (existing) return new Response('RUT already registered', { status: 409 });

  // 2. Crear auth user
  const { data: authData, error: authError } = await supabase.auth.admin
    .createUser({ email, password, email_confirm: true });
  if (authError) return new Response(authError.message, { status: 400 });

  // 3. Insertar perfil
  const { error: profileError } = await supabase.from('profiles')
    .insert({ user_id: authData.user.id, name, rut, address: '', phone: '' });
  if (profileError) {
    // Rollback: borrar auth user
    await supabase.auth.admin.deleteUser(authData.user.id);
    return new Response(profileError.message, { status: 409 });
  }

  return new Response(JSON.stringify({ user_id: authData.user.id }));
});
```

**Ventaja**: Todo atómico en el servidor. No hay race condition ni usuario huérfano.
**Desventaja**: Requiere deploy de Edge Function y manejo de `SUPABASE_SERVICE_ROLE_KEY`.

---

## Recomendación

Para empezar, usar el **flujo de cliente** (RPC + signUp + insert) porque es más simple y no requiere infraestructura extra. Si vemos problemas de race condition en producción, migrar a la **Edge Function**.
