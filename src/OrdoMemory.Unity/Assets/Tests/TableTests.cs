using NUnit.Framework;

namespace OrdoMemory.Unity.Tests
{
    public enum Kind : byte
    {
        A,
        B
    }

    [OrdoTable]
    public readonly partial struct Item
    {
        [PrimaryKey] public readonly uint Id;

        [SecondaryKey(Unique = true)] public readonly int Code;

        [SecondaryKey] public readonly string Name;

        [SecondaryKey(IndexKind.Hash)] public readonly Kind Kind;
    }

    public class TableTests
    {
        [Test]
        public void GeneratedTableWorks()
        {
            var table = new ItemTable();
            Assert.AreEqual(InsertResult.Success, table.TryInsert(new Item(1, "alice", Kind.A), out var alice));
            Assert.AreEqual(InsertResult.Success, table.TryInsert(new Item(2, "bob", Kind.B), out _));
            Assert.AreEqual(InsertResult.Duplicate, table.TryInsert(new Item(1, "carol", Kind.A), out _));

            Assert.IsTrue(table.TryFind(alice, out var row));
            Assert.AreEqual("alice", row.Name);
            Assert.IsTrue(table.TryFindByCode(2, out row));
            Assert.AreEqual("bob", row.Name);

            Assert.IsTrue(table.Remove(alice));
            Assert.AreEqual(1, table.Count);
        }
    }
}
