"""Optional local stdio MCP server. Only reads one configured user's training data.
Install: python -m pip install 'mcp>=1.12,<2'
Run: set NEUROFIT_MCP_UID to your Firebase UID, then python training_mcp.py
"""
import json
import os
from pymongo import MongoClient
from mcp.server.fastmcp import FastMCP

mcp = FastMCP('NeuroFit training history')
uid = os.environ.get('NEUROFIT_MCP_UID')
if not uid:
    raise RuntimeError('Set NEUROFIT_MCP_UID to the account whose history may be read')
client = MongoClient(os.environ.get('MONGODB_URI', 'mongodb://127.0.0.1:27017/neurofit'))
db = client.get_default_database()
if db is None:
    db = client['neurofit']


def entities(kind):
    records = {}
    for event in db.training_operations.find({'uid': uid, 'kind': kind}, {'_id': 0}).sort([('clock', 1), ('device', 1), ('id', 1)]):
        record = records.setdefault(event['entity'], {'id': event['entity']})
        record.update(event['fields'])
    return [r for r in records.values() if not r.get('deleted')]


@mcp.tool()
def workout_history(limit: int = 20) -> str:
    """Read recent workout sessions and recorded sets, up to 100 workouts."""
    rows = sorted(entities('session'), key=lambda r: r.get('date', ''), reverse=True)
    return json.dumps(rows[:max(1, min(limit, 100))], ensure_ascii=False)


@mcp.tool()
def weekly_routines() -> str:
    """Read the current workout routines. Does not change plans."""
    return json.dumps(entities('routine'), ensure_ascii=False)


@mcp.tool()
def body_weight_history(limit: int = 30) -> str:
    """Read logged body weights, up to 365 measurements."""
    rows = sorted(entities('weight'), key=lambda r: r.get('date', ''), reverse=True)
    return json.dumps(rows[:max(1, min(limit, 365))], ensure_ascii=False)


if __name__ == '__main__':
    mcp.run(transport='stdio')
