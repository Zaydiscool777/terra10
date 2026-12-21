{-# LANGUAGE BlockArguments, LexicalNegation, MultiWayIf, RecordWildCards #-}

module Lib where

import Types
import Utils

import Raylib.Core.Textures as Texture (drawTextureV)
import Raylib.Core.Text (drawText, measureText)
import Raylib.Types.Core (Rectangle (..), Vector2)
import Raylib.Types.Core.Textures as Textures (Texture)
import Raylib.Types (Camera2D (..))
import Raylib.Util.Colors (white, black)
import Raylib.Util.GUI (guiButton, guiSpinner)

import Control.Lens
  (Field1 (_1), Field2 (_2), Field3 (_3),
  (%~), (&), (.~), (^.), (^?!),
  itoList, traversed, ix)
import Control.Monad (forM_, unless)
import qualified Data.Map as M
import Linear (R1 (_x), R2 (_y), V2 (V2))
import Data.List (find, uncons)
import Text.Read (readMaybe)

-- thanks to https://discord.com/users/1276891525451743295
drawtiles :: [[Char]] -> M.Map Char Texture -> IO ()
drawtiles l i = forM_ (ixtiles l) \((r, c), i') -> case M.lookup i' i of
  Just tex -> drawTextureV tex (fromIntegral . (* tilesLen) <$> V2 r c) white
  Nothing -> return () -- error $ "failed texture lookup: " ++ show (i', x, y)

drawplayer :: Vector2 -> Texture -> IO ()
drawplayer v i = drawTextureV i (v - pure playerRad) white

drawenems :: [Vector2] -> Texture -> IO ()
drawenems v' i = forM_ v' \v -> drawTextureV i (v - pure enemRad) white

drawkeys :: [V2 Int] -> Texture -> IO ()
drawkeys v' i = forM_ v' \v -> drawTextureV i (fromIntegral . (* tilesLen) <$> v) white

drawhud :: [a] -> IO ()
drawhud x = unless (null x) $ drawText ("keys: " ++ show (length x)) 20 20 25 black

drawgui :: Vector2 -> Int -> Int -> IO (Either Int Int)
drawgui (V2 w h) n s = do
  (_, i) <- guiSpinner Rectangle {
    rectangle'x = 0,
    rectangle'y = 0,
    rectangle'width = w,
    rectangle'height = h / 2
  } Nothing s 0 (pred n) True
  b <- guiButton Rectangle {
    rectangle'x = 0,
    rectangle'y = h / 2,
    rectangle'width = w,
    rectangle'height = h / 2
  } (Just "enter")
  return $ (if b then Right else Left) i

drawmain :: Vector2 -> IO Bool
drawmain (V2 w h) = do
  tw <- measureText "game" 240
  drawText "game" ((floor w `div` 2) - (tw `div` 2)) (floor h `div` 6) 240 black
  guiButton Rectangle {
    rectangle'x = 0,
    rectangle'y = h / 2,
    rectangle'width = w,
    rectangle'height = h / 2
  } (Just "start")

drawpause :: Vector2 -> IO Bool
drawpause (V2 w h) = do
  tw <- measureText "paused" 240
  drawText "paused" ((floor w `div` 2) - (tw `div` 2)) (floor h `div` 6) 240 black
  guiButton Rectangle {
    rectangle'x = 0,
    rectangle'y = h / 2,
    rectangle'width = w,
    rectangle'height = h / 2
  } (Just "resume")

inputted :: Model -> Model
inputted m@(Level l@(LevelData {..}) p) =
  case chlvl (length (p^.levels)) l of
    Continue -> m & _LevelData %~ \l' -> l' &
      (player %~ move l)
      . (enemies.traversed %~ updenem _tilemap)
      . chkenems
      . chkfall _tilemap
      . chkspks _tilemap
      . (keys %~ filter (not . chkkey l')) -- uh
      . chkpts _tilemap
    LevelsEnd -> MainM p
    Next -> Level (tolevel (p^.levels) (succ _lvlnum)) p
inputted m = m

move :: LevelData -> Player -> Player
move l Player {..} =
  Player {_ppos = p' + t', _uvel = V2 0 0, _tvel = t', _air = a'}
  where
    l' = [intToRect ca | (ca, d) <- ixtiles (l^.tilemap), d == '1']
    l'2 = if null (l^.keys) then [] else
      [intToRect ca | (ca, d) <- ixtiles (l^.tilemap), d == 'q']
    t1 = (_uvel + V2 0 1 +) $ _tvel & _x %~ (* 0.7)
    (p', t', a') = foldr block (_ppos, t1, _air) (l' ++ l'2)

block :: Rectangle -> (Vector2, Vector2, Bool) -> (Vector2, Vector2, Bool)
block (Rectangle rx ry rw rh) t@(V2 px py, V2 tx ty, _) = (blockv . blockh) t
  where
    pr = playerRad
    -- thanks to https://discord.com/users/1276891525451743295
    blockv = if
      | not (px + pr > rx && px - pr < rx + rw) -> id
      | py + pr <= ry && py + ty + pr >= ry ->
        (_1._y .~ ry - pr) . (_2._y .~ 0) . (_3 .~ False)
      | py - pr >= ry + rh && py + ty - pr <= ry + rh ->
        (_1._y .~ ry + rh + pr) . (_2._y .~ 0)
      | otherwise -> id
    blockh = if
      | not (py + pr > ry && py - pr < ry + rh) -> id
      | px + pr <= rx && px + tx + pr >= rx ->
        (_1._x .~ rx - pr) . (_2._x .~ 0)
      | px - pr >= rx + rw && px + tx - pr <= rx + rw ->
        (_1._x .~ rx + rw + pr) . (_2._x .~ 0)
      | otherwise -> id

updenem :: [[Char]] -> Enemy -> Enemy -- very similar to move.
updenem l Enemy {..} =
  Enemy {_epos = p' + v', _evel = v', _euvel = v'', _eflipt = f}
  where
    l' = [intToRect ca | (ca, d) <- ixtiles l, d `elem` "15"]
    t1 = (_euvel + V2 0 1 +) $ _evel & _x %~ (* 0.7)
    (p', v', _) = foldr block (_epos, t1, False) l'
    flips = (v'^._x) == 0 && _eflipt == 0
    v'' = applyItWhen (_x %~ negate) _euvel flips
    f = if flips then 5 else 0 `max` pred _eflipt

chkenems :: LevelData -> LevelData
chkenems l = applyItWhen killpl l $
  any (chkpsq enemRad (l^.player) . (^.epos)) (l^.enemies)

chkfall :: [[Char]] -> LevelData -> LevelData
chkfall t l = applyItWhen killpl l $
  l^.player.ppos._y > fromIntegral
    ((length t + 5) * tilesLen)

chkspks :: [[Char]] -> LevelData -> LevelData
chkspks n l = applyItWhen killpl l $
  any (chkpsq tilesLen (l^.player) . tileToScale) [x | (x, '9') <- ixtiles n]

chkkey :: Integral a => LevelData -> V2 a -> Bool
chkkey l' = chkpsq tilesLen (l'^.player) . fmap (fromIntegral . (* tilesLen))

chkpts :: [[Char]] -> LevelData -> LevelData
chkpts n l = l &
  case find (chkpsq tilesLen (l^.player))
  [tileToScale x | (x, '8') <- ixtiles n] of
    Nothing -> id
    Just x -> chkpt .~ (tilesLen / 2) + x

chkpsq :: Float -> Player -> Vector2 -> Bool
chkpsq er p' (V2 ex ey) =
  px + pr >= ex
  && ex + er >= px
  && py + pr >= ey
  && ey + er >= py
  where
    V2 px py = p'^.ppos + p'^.tvel
    pr = playerRad

killpl :: LevelData -> LevelData
killpl l = l & player.ppos .~ l^.chkpt

chlvl :: Int -> LevelData -> Chlvl -- Int: how many levels there are
chlvl n l = if
  | not $ null (l^.keys) -> Continue
  | null at_blocks -> Continue
  | succ (l^.lvlnum) >= n -> LevelsEnd
  | otherwise -> Next
  where
    at_blocks = [b | b@(x, '2') <- ixtiles (l^.tilemap),
      chkpsq tilesLen (l^.player) (tileToScale x)]

tolevel :: [LoadData] -> Int -> LevelData
tolevel ls n = restart n t (startPos ld) (startEnems t) (startKeys t)
  where
    ld = ls^?!ix n
    t = ld^.ltiles

startPos :: LoadData -> Vector2
startPos ld = (+ (tilesLen / 2)) . tileToScale $ ld^.stpos

startEnems :: [[Char]] -> [Enemy]
startEnems l =
  [Enemy {_epos = x, _evel = pure 0, _euvel = V2 hvel 0, _eflipt = 0} |
  (ca, d) <- ixtiles l, d `elem` "46",
  let x = ((+ pure (tilesLen / 2)) . tileToScale) ca,
  let hvel = if d == '6' then -5 else 5]

startKeys :: [[Char]] -> [V2 Int]
startKeys l = [V2 a b | ((a, b), '7') <- ixtiles l]

ixtiles :: [[Char]] -> [((Int, Int), Char)]
ixtiles l = [((c, a), d) |
  (a, b) <- itoList l, -- a is column number
  (c, d) <- itoList b]

readLoad :: String -> Maybe LoadData
readLoad inp = do
  (s, x) <- uncons (lines inp)
  s' <- readMaybe s
  return LoadData {
    _ltiles = x,
    _stpos = s'
  }

smoothCamera :: Vector2 -> Camera2D -> Camera2D
smoothCamera v (Camera2D a b _ _) =
  Camera2D {
    camera2D'offset = 0,
    camera2D'target = v,
    camera2D'rotation = 0,
    camera2D'zoom = 1
  }

restart :: Int -> [[Char]] -> Vector2 -> [Enemy] -> [V2 Int] -> LevelData
restart lvlnum_ tilemap_ ppos_ enemies_ keys_ = LevelData {
  _player = Player {
    _ppos = ppos_,
    _uvel = V2 0 0,
    _tvel = V2 0 0,
    _air = True
  },
  _lvlnum = lvlnum_,
  _enemies = enemies_,
  _keys = keys_,
  _chkpt = ppos_,
  _tilemap = tilemap_,
  _campos = Camera2D {
    camera2D'offset = ppos_,
    camera2D'target = 0, -- they will be added up in smoothCamera anyway
    camera2D'rotation = 0,
    camera2D'zoom = 1
  }
}
