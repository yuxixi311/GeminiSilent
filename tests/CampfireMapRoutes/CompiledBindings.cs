using System.Reflection;
using System.Reflection.Emit;
using System.Reflection.Metadata;
using System.Reflection.Metadata.Ecma335;
using System.Reflection.PortableExecutable;

// Reads only the mod that this test built. No host code is decompiled or executed.
internal sealed class CompiledBindings : IDisposable
{
    readonly Stream stream;
    readonly PEReader pe;
    readonly MetadataReader md;
    readonly Dictionary<string,TypeDefinition> types;
    static readonly Dictionary<short,OpCode> Ops = typeof(OpCodes).GetFields(BindingFlags.Public | BindingFlags.Static)
        .Select(x => (OpCode)x.GetValue(null)!).ToDictionary(o => o.Value);

    internal CompiledBindings(string path)
    {
        stream = File.OpenRead(path); pe = new PEReader(stream); md = pe.GetMetadataReader();
        types = md.TypeDefinitions.Select(h => md.GetTypeDefinition(h))
            .Where(t => md.GetString(t.Namespace) == "GeminiSilent.Patches" ||
                (md.GetString(t.Namespace) == "GeminiSilent" && md.GetString(t.Name) == "GeminiSilentConfig"))
            .ToDictionary(t => md.GetString(t.Name));
    }
    internal string[] MethodNames(string type) => types[type].GetMethods()
        .Select(h => md.GetString(md.GetMethodDefinition(h).Name)).ToArray();
    MethodDefinition Method(string type, string name) => types[type].GetMethods().Select(h => md.GetMethodDefinition(h))
        .Single(m => md.GetString(m.Name) == name);

    internal string[] Attributes(string type, string name) => Method(type,name).GetCustomAttributes().Select(h =>
    {
        var ctor = md.GetCustomAttribute(h).Constructor;
        if (ctor.Kind != HandleKind.MemberReference) return "";
        var attrType = md.GetMemberReference((MemberReferenceHandle)ctor).Parent;
        return attrType.Kind == HandleKind.TypeReference ? md.GetString(md.GetTypeReference((TypeReferenceHandle)attrType).Name) : "";
    }).ToArray();
    string MemberName(EntityHandle h) => h.Kind switch
    {
        HandleKind.MemberReference => md.GetString(md.GetMemberReference((MemberReferenceHandle)h).Name),
        HandleKind.MethodDefinition => md.GetString(md.GetMethodDefinition((MethodDefinitionHandle)h).Name),
        HandleKind.FieldDefinition => md.GetString(md.GetFieldDefinition((FieldDefinitionHandle)h).Name),
        HandleKind.MethodSpecification => MemberName(md.GetMethodSpecification((MethodSpecificationHandle)h).Method),
        _ => ""
    };
    internal List<string> Tokens(string type, string name)
    {
        var bytes = pe.GetMethodBody(Method(type,name).RelativeVirtualAddress).GetILBytes()!;
        var result = new List<string>();
        for (int i=0; i<bytes.Length;)
        {
            int first = bytes[i++];
            var op = Ops[unchecked((short)(first == 0xFE ? 0xFE00 | bytes[i++] : first))];
            switch (op.OperandType)
            {
                case OperandType.InlineString:
                    var text = md.GetUserString(MetadataTokens.UserStringHandle(BitConverter.ToInt32(bytes,i) & 0xFFFFFF));
                    result.Add(text); i+=4; break;
                case OperandType.InlineMethod:
                case OperandType.InlineField:
                    result.Add(MemberName(MetadataTokens.EntityHandle(BitConverter.ToInt32(bytes,i)))); i+=4; break;
                case OperandType.ShortInlineVar: case OperandType.ShortInlineI: case OperandType.ShortInlineBrTarget:
                    i++; break;
                case OperandType.InlineVar: i+=2; break;
                case OperandType.InlineSwitch: i+=4+4*BitConverter.ToInt32(bytes,i); break;
                case OperandType.InlineI8: case OperandType.InlineR: i+=8; break;
                case OperandType.InlineNone: break;
                default: i+=4; break;
            }
        }
        return result;
    }
    public void Dispose() { pe.Dispose(); stream.Dispose(); }
}
