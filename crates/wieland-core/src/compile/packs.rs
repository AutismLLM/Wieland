use std::path::{Path, PathBuf};

use super::{Artifact, CompileError, render_all};
use crate::corpus::Corpus;
use crate::rule::Pack;

pub fn pack_root(rules_root: &Path, pack: impl Into<Pack>) -> PathBuf {
    match pack.into().dir() {
        Some(dir) => rules_root.join(dir),
        None => rules_root.to_path_buf(),
    }
}

pub fn load_pack(rules_root: &Path, pack: impl Into<Pack>) -> Result<Option<Corpus>, CompileError> {
    let pack = pack.into();
    let root = pack_root(rules_root, pack);
    if !root.is_dir() {
        return Ok(None);
    }
    let corpus = Corpus::load(&root).map_err(|err| CompileError::Pack {
        message: format!("loading {} pack: {err}", pack.name()),
    })?;
    if let Some(stray) = corpus
        .rules
        .iter()
        .find(|r| r.language != pack.language || r.module != pack.module)
    {
        let says = Pack {
            language: stray.language,
            module: stray.module,
        };
        return Err(CompileError::Pack {
            message: format!(
                "{}: rule `{}` belongs to {} but sits in the {} pack",
                stray.path.display(),
                stray.id,
                says.name(),
                pack.name()
            ),
        });
    }
    if corpus.is_empty() {
        return Ok(None);
    }
    Ok(Some(corpus))
}

pub fn render_packs(rules_root: &Path) -> Result<Vec<Artifact>, CompileError> {
    let mut artifacts = Vec::new();
    for pack in Pack::all() {
        if let Some(corpus) = load_pack(rules_root, pack)? {
            artifacts.extend(render_all(&corpus)?);
        }
    }
    Ok(artifacts)
}
