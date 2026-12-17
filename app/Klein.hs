-- from: Claude
module Klein (main) where

import Data_ (load)
import Types (LoadData, ltiles, stpos)

import Control.Lens ((^.), itraverse_)
import System.Directory (createDirectoryIfMissing)
import Text.Printf (printf)

-- file format:
--   first line: start position, "x y"
--   every other line: one row of tiles, same as _ltiles
writeLoad :: LoadData -> String
writeLoad l = unlines $ show (l^.stpos) : l^.ltiles

-- writes level n to levels/nn.txt (zero-padded so they sort in order)
main :: IO ()
main = do
  createDirectoryIfMissing True "levels"
  itraverse_ (\i l -> writeFile (printf "levels/%02d.txt" i) (writeLoad l)) load
