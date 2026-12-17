package mobile;

using StringTools;

/**
 * VS Sonic mobile port: phones use OpenGL ES, which is stricter than desktop OpenGL.
 * Most shadertoy-style shaders of the mod do things like
 *     vec2 uv = openfl_TextureCoordv.xy;      // at the top of the file, outside any function
 * That is fine on PC but an error on many phone GPUs ("initializer must be a constant expression").
 * This moves those initializations to the beginning of main(), so the shader works everywhere.
 */
class ShaderFixer
{
	static var globalInit:EReg = ~/^(\s*)(lowp\s+|mediump\s+|highp\s+)?(float|int|bool|vec2|vec3|vec4|ivec2|ivec3|ivec4|mat2|mat3|mat4)\s+([A-Za-z_]\w*)\s*=\s*([^;]+);(.*)$/;
	static var mainDecl:EReg = ~/void\s+(main|mainImage)\s*\(\s*(void)?\s*\)\s*\{/;

	public static function fixFragment(src:String):String
	{
		if (src == null) return src;
		try
		{
			var lines = src.split('\n');
			var depth:Int = 0;
			var moved:Array<String> = [];
			for (i in 0...lines.length)
			{
				var line = lines[i];
				var trimmed = line.ltrim();
				if (depth == 0 && !trimmed.startsWith('#') && !trimmed.startsWith('//') && !trimmed.startsWith('const ')
					&& !trimmed.startsWith('uniform ') && !trimmed.startsWith('varying ') && !trimmed.startsWith('attribute ')
					&& globalInit.match(line))
				{
					var expr = globalInit.matched(5);
					// only non-constant initializers need to move
					if (needsMove(expr))
					{
						var prefix = globalInit.matched(1) + (globalInit.matched(2) != null ? globalInit.matched(2) : '');
						lines[i] = prefix + globalInit.matched(3) + ' ' + globalInit.matched(4) + ';' + globalInit.matched(6);
						moved.push(globalInit.matched(4) + ' = ' + expr + ';');
					}
				}
				for (c in 0...line.length)
				{
					var ch = line.charAt(c);
					if (ch == '/' && c + 1 < line.length && line.charAt(c + 1) == '/') break;
					if (ch == '{') depth++;
					else if (ch == '}') depth--;
				}
				if (depth < 0) depth = 0;
			}
			if (moved.length == 0) return src;

			var out = lines.join('\n');
			if (mainDecl.match(out))
			{
				var pos = mainDecl.matchedPos();
				var insertAt = pos.pos + pos.len;
				out = out.substr(0, insertAt) + '\n\t' + moved.join('\n\t') + '\n' + out.substr(insertAt);
				return out;
			}
		}
		catch (e:Dynamic)
		{
			trace('ShaderFixer: $e');
		}
		return src;
	}

	static function needsMove(expr:String):Bool
	{
		return expr.contains('openfl_') || expr.contains('gl_') || expr.contains('bitmap') || expr.contains('texture')
			|| ~/\b[a-zA-Z_]\w*\s*\(/.match(expr) && !~/^\s*(vec[234]|mat[234]|float|int|bool)\s*\(\s*[-0-9.,\s]*\)\s*$/.match(expr);
	}
}
